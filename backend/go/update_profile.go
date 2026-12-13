package main

import (
	"crypto/sha256"
	"database/sql"
	"encoding/hex"
	"encoding/json"
	"errors"
	"io"
	"log"
	"net/http"
	"net/mail"
	"regexp"
	"strings"
	"unicode/utf8"
)

type UpdateProfileRequest struct {
	FullName string `json:"full_name"`
	Email    string `json:"email"`
	WhatsApp string `json:"whatsapp"`
}

type UpdateProfileResponse struct {
	Success bool                   `json:"success"`
	Message string                 `json:"message"`
	User    map[string]interface{} `json:"user,omitempty"`
}

func updateProfileHandler(db *sql.DB) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		w.Header().Set("Cache-Control", "no-store")

		respond := func(status int, success bool, message string) {
			w.WriteHeader(status)
			_ = json.NewEncoder(w).Encode(UpdateProfileResponse{
				Success: success,
				Message: message,
			})
		}

		// 1. Validasi Bearer Token
		parts := strings.Fields(r.Header.Get("Authorization"))

		if len(parts) != 2 ||
			!strings.EqualFold(parts[0], "Bearer") ||
			len(parts[1]) != 64 {
			respond(401, false, "Token login tidak valid")
			return
		}

		token := parts[1]

		if _, err := hex.DecodeString(token); err != nil {
			respond(401, false, "Token login tidak valid")
			return
		}

		hash := sha256.Sum256([]byte(token))
		tokenHash := hex.EncodeToString(hash[:])

		// 2. Pastikan sesi pelanggan aktif
		var userID int64

		err := db.QueryRowContext(
			r.Context(),
			`SELECT u.id
             FROM user_sessions s
             JOIN users u ON u.id = s.user_id
             WHERE s.token_hash = ?
               AND s.revoked_at IS NULL
               AND s.expires_at > UTC_TIMESTAMP()
             LIMIT 1`,
			tokenHash,
		).Scan(&userID)

		if errors.Is(err, sql.ErrNoRows) {
			respond(401, false, "Sesi login tidak valid atau sudah berakhir")
			return
		}

		if err != nil {
			log.Println("Gagal validasi sesi update profil:", err)
			respond(500, false, "Gagal memeriksa sesi login")
			return
		}

		// 3. Baca JSON dari Flutter
		r.Body = http.MaxBytesReader(w, r.Body, 4096)
		decoder := json.NewDecoder(r.Body)
		decoder.DisallowUnknownFields()

		var input UpdateProfileRequest

		if err := decoder.Decode(&input); err != nil {
			respond(400, false, "Format data profil tidak valid")
			return
		}

		var extra interface{}
		if err := decoder.Decode(&extra); err != io.EOF {
			respond(400, false, "Request harus berisi satu objek JSON")
			return
		}

		name := strings.TrimSpace(input.FullName)
		email := strings.ToLower(strings.TrimSpace(input.Email))
		whatsapp := strings.TrimSpace(input.WhatsApp)

		// 4. Validasi data
		if name == "" || email == "" {
			respond(400, false, "Nama dan email wajib diisi")
			return
		}

		if utf8.RuneCountInString(name) > 255 || len(email) > 255 {
			respond(400, false, "Nama atau email terlalu panjang")
			return
		}

		parsedEmail, err := mail.ParseAddress(email)
		if err != nil || parsedEmail.Address != email {
			respond(400, false, "Format email tidak valid")
			return
		}

		validPhone := regexp.MustCompile(`^\+?[0-9]{9,15}$`)

		if whatsapp != "" && !validPhone.MatchString(whatsapp) {
			respond(400, false, "Nomor WhatsApp harus berisi 9-15 digit")
			return
		}

		// 5. Cek email pengguna lain
		var otherID int64

		err = db.QueryRowContext(
			r.Context(),
			"SELECT id FROM users WHERE email = ? AND id <> ? LIMIT 1",
			email,
			userID,
		).Scan(&otherID)

		if err == nil {
			respond(409, false, "Email sudah digunakan pengguna lain")
			return
		}

		if !errors.Is(err, sql.ErrNoRows) {
			log.Println("Gagal cek email:", err)
			respond(500, false, "Gagal memeriksa email")
			return
		}

		// 6. Simpan ke MariaDB
		var phone sql.NullString

		if whatsapp != "" {
			phone = sql.NullString{
				String: whatsapp,
				Valid:  true,
			}
		}

		_, err = db.ExecContext(
			r.Context(),
			`UPDATE users
             SET name = ?,
                 email = ?,
                 phone = ?,
                 updated_at = UTC_TIMESTAMP()
             WHERE id = ?`,
			name,
			email,
			phone,
			userID,
		)

		if err != nil {
			// Indeks email unik tetap melindungi dari
			// perubahan bersamaan oleh pengguna lain.
			if strings.Contains(err.Error(), "1062") ||
				strings.Contains(err.Error(), "Duplicate entry") {
				respond(409, false, "Email sudah digunakan pengguna lain")
				return
			}

			log.Println("Gagal update profil:", err)
			respond(500, false, "Gagal menyimpan profil")
			return
		}

		// 7. Kirim data yang berhasil disimpan
		w.WriteHeader(http.StatusOK)
		_ = json.NewEncoder(w).Encode(UpdateProfileResponse{
			Success: true,
			Message: "Profil berhasil diperbarui",
			User: map[string]interface{}{
				"id":        userID,
				"full_name": name,
				"email":     email,
				"whatsapp":  whatsapp,
			},
		})
	}
}
