package main

import (
	"crypto/sha256"
	"database/sql"
	"encoding/hex"
	"encoding/json"
	"errors"
	"log"
	"net/http"
	"strings"
)

// ============================================
// RESPONS API PROFIL PELANGGAN
// ============================================
type MeResponse struct {
	Success bool       `json:"success"`
	Message string     `json:"message"`
	User    *LoginUser `json:"user,omitempty"`
}

// ============================================
// ENDPOINT GET /api/me
// MENGAMBIL PROFIL PELANGGAN
// ============================================
func meHandler(db *sql.DB) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {

		w.Header().Set("Content-Type", "application/json")
		w.Header().Set("Cache-Control", "no-store")

		// ====================================
		// 1. AMBIL TOKEN DARI HEADER
		// ====================================
		authHeader := r.Header.Get("Authorization")
		parts := strings.Fields(authHeader)

		if len(parts) != 2 ||
			!strings.EqualFold(parts[0], "Bearer") ||
			len(parts[1]) != 64 {

			w.WriteHeader(http.StatusUnauthorized)

			_ = json.NewEncoder(w).Encode(MeResponse{
				Success: false,
				Message: "Token login tidak valid",
			})
			return
		}

		token := parts[1]

		// ====================================
		// 2. VALIDASI FORMAT TOKEN HEXADECIMAL
		// ====================================
		if _, err := hex.DecodeString(token); err != nil {

			w.WriteHeader(http.StatusUnauthorized)

			_ = json.NewEncoder(w).Encode(MeResponse{
				Success: false,
				Message: "Token login tidak valid",
			})
			return
		}

		// ====================================
		// 3. HITUNG SHA-256 TOKEN
		// ====================================
		hash := sha256.Sum256([]byte(token))
		tokenHash := hex.EncodeToString(hash[:])

		var user LoginUser
		var phone sql.NullString

		// ====================================
		// 4. AMBIL DATA SESI DAN PENGGUNA
		//
		// TABEL:
		// user_sessions
		// users
		//
		// DATABASE:
		// fotostudio
		// ====================================
		err := db.QueryRowContext(
			r.Context(),
			`SELECT
				u.id,
				u.name,
				u.email,
				u.phone
			FROM user_sessions s
			JOIN users u ON u.id = s.user_id
			WHERE s.token_hash = ?
			  AND s.revoked_at IS NULL
			  AND s.expires_at > UTC_TIMESTAMP()
			LIMIT 1`,
			tokenHash,
		).Scan(
			&user.ID,
			&user.FullName,
			&user.Email,
			&phone,
		)

		// ====================================
		// 5. SESI TIDAK DITEMUKAN
		// ====================================
		if errors.Is(err, sql.ErrNoRows) {

			w.WriteHeader(http.StatusUnauthorized)

			_ = json.NewEncoder(w).Encode(MeResponse{
				Success: false,
				Message: "Sesi tidak ditemukan atau sudah berakhir",
			})
			return
		}

		// ====================================
		// 6. ERROR DATABASE
		// ====================================
		if err != nil {

			log.Println(
				"Gagal memeriksa sesi pelanggan:",
				err,
			)

			w.WriteHeader(http.StatusInternalServerError)

			_ = json.NewEncoder(w).Encode(MeResponse{
				Success: false,
				Message: "Gagal memeriksa sesi login",
			})
			return
		}

		// ====================================
		// 7. MENGISI NOMOR WHATSAPP
		//
		// Laravel: users.phone
		// Flutter: user.whatsapp
		// ====================================
		if phone.Valid {
			user.WhatsApp = phone.String
		} else {
			user.WhatsApp = ""
		}

		// ====================================
		// 8. MENGEMBALIKAN PROFIL PELANGGAN
		// ====================================
		w.WriteHeader(http.StatusOK)

		_ = json.NewEncoder(w).Encode(MeResponse{
			Success: true,
			Message: "Sesi login masih aktif",
			User:    &user,
		})
	}
}
