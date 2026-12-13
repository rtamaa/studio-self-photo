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
	"strings"
	"unicode/utf8"

	"golang.org/x/crypto/bcrypt"
)

// ============================================
// REQUEST GANTI PASSWORD
// ============================================
type ChangePasswordRequest struct {
	CurrentPassword string `json:"current_password"`
	NewPassword     string `json:"new_password"`
}

// ============================================
// RESPONSE GANTI PASSWORD
// ============================================
type ChangePasswordResponse struct {
	Success bool   `json:"success"`
	Message string `json:"message"`
}

// ============================================
// PUT /api/password
// ============================================
func changePasswordHandler(db *sql.DB) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		w.Header().Set("Cache-Control", "no-store")

		respond := func(status int, success bool, message string) {
			w.WriteHeader(status)
			_ = json.NewEncoder(w).Encode(ChangePasswordResponse{
				Success: success,
				Message: message,
			})
		}

		// =====================================
		// 1. VALIDASI BEARER TOKEN
		// =====================================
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

		// =====================================
		// 2. BACA INPUT JSON
		// =====================================
		r.Body = http.MaxBytesReader(w, r.Body, 4096)

		decoder := json.NewDecoder(r.Body)
		decoder.DisallowUnknownFields()

		var input ChangePasswordRequest

		if err := decoder.Decode(&input); err != nil {
			respond(400, false, "Format data password tidak valid")
			return
		}

		var extra interface{}
		if err := decoder.Decode(&extra); err != io.EOF {
			respond(400, false, "Request harus berisi satu objek JSON")
			return
		}

		// =====================================
		// 3. VALIDASI PASSWORD
		// =====================================
		if input.CurrentPassword == "" ||
			input.NewPassword == "" {
			respond(400, false, "Semua kolom password wajib diisi")
			return
		}

		if utf8.RuneCountInString(input.NewPassword) < 8 {
			respond(400, false, "Password baru minimal 8 karakter")
			return
		}

		// Bcrypt memiliki batas 72 byte.
		if len([]byte(input.NewPassword)) > 72 {
			respond(400, false, "Password baru maksimal 72 byte")
			return
		}

		if input.CurrentPassword == input.NewPassword {
			respond(400, false, "Password baru harus berbeda")
			return
		}

		// =====================================
		// 4. MULAI TRANSAKSI DATABASE
		// =====================================
		tx, err := db.BeginTx(r.Context(), nil)
		if err != nil {
			log.Println("Gagal memulai transaksi password:", err)
			respond(500, false, "Gagal memproses perubahan password")
			return
		}
		defer tx.Rollback()

		// =====================================
		// 5. PERIKSA SESI DAN PASSWORD LAMA
		// =====================================
		var userID int64
		var passwordHash string

		err = tx.QueryRowContext(
			r.Context(),
			`SELECT u.id, u.password
			 FROM user_sessions s
			 JOIN users u ON u.id = s.user_id
			 WHERE s.token_hash = ?
			   AND s.revoked_at IS NULL
			   AND s.expires_at > UTC_TIMESTAMP()
			 LIMIT 1`,
			tokenHash,
		).Scan(&userID, &passwordHash)

		if errors.Is(err, sql.ErrNoRows) {
			respond(401, false, "Sesi login sudah berakhir")
			return
		}

		if err != nil {
			log.Println("Gagal memeriksa sesi password:", err)
			respond(500, false, "Gagal memeriksa akun")
			return
		}

		// =====================================
		// 6. COCOKKAN PASSWORD LAMA
		// =====================================
		err = bcrypt.CompareHashAndPassword(
			[]byte(passwordHash),
			[]byte(input.CurrentPassword),
		)

		if err != nil {
			respond(400, false, "Password saat ini salah")
			return
		}

		// =====================================
		// 7. HASH PASSWORD BARU
		// =====================================
		newHash, err := bcrypt.GenerateFromPassword(
			[]byte(input.NewPassword),
			bcrypt.DefaultCost,
		)

		if err != nil {
			log.Println("Gagal membuat hash password:", err)
			respond(500, false, "Gagal mengamankan password baru")
			return
		}

		// =====================================
		// 8. SIMPAN PASSWORD BARU
		// =====================================
		result, err := tx.ExecContext(
			r.Context(),
			`UPDATE users
			 SET password = ?,
			     updated_at = UTC_TIMESTAMP()
			 WHERE id = ?
			   AND password = ?`,
			string(newHash),
			userID,
			passwordHash,
		)

		if err != nil {
			log.Println("Gagal update password:", err)
			respond(500, false, "Gagal menyimpan password")
			return
		}

		affected, err := result.RowsAffected()
		if err != nil || affected != 1 {
			respond(409, false, "Data akun telah berubah. Coba lagi")
			return
		}

		// =====================================
		// 9. CABUT SEMUA SESI AKUN
		// =====================================
		_, err = tx.ExecContext(
			r.Context(),
			`UPDATE user_sessions
			 SET revoked_at = UTC_TIMESTAMP()
			 WHERE user_id = ?
			   AND revoked_at IS NULL`,
			userID,
		)

		if err != nil {
			log.Println("Gagal mencabut sesi:", err)
			respond(500, false, "Gagal mengakhiri sesi login")
			return
		}

		// =====================================
		// 10. SIMPAN TRANSAKSI
		// =====================================
		if err := tx.Commit(); err != nil {
			log.Println("Gagal commit password:", err)
			respond(500, false, "Gagal menyelesaikan perubahan password")
			return
		}

		respond(
			http.StatusOK,
			true,
			"Password berhasil diganti. Silakan login kembali.",
		)
	}
}
