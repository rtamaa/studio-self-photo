package main

import (
	"crypto/sha256"
	"database/sql"
	"encoding/hex"
	"encoding/json"
	"log"
	"net/http"
	"strings"
	"time"
)

type LogoutResponse struct {
	Success bool   `json:"success"`
	Message string `json:"message"`
}

func sendLogoutJSON(
	w http.ResponseWriter,
	status int,
	response LogoutResponse,
) {
	w.Header().Set("Content-Type", "application/json")
	w.Header().Set("Cache-Control", "no-store")
	w.WriteHeader(status)

	if err := json.NewEncoder(w).Encode(response); err != nil {
		log.Println("Gagal mengirim respons logout:", err)
	}
}

// POST /api/logout
func logoutHandler(db *sql.DB) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {

		// Ambil token dari header Authorization.
		parts := strings.Fields(r.Header.Get("Authorization"))

		if len(parts) != 2 ||
			!strings.EqualFold(parts[0], "Bearer") ||
			len(parts[1]) != 64 {

			sendLogoutJSON(
				w,
				http.StatusUnauthorized,
				LogoutResponse{
					Success: false,
					Message: "Token login tidak valid",
				},
			)
			return
		}

		token := parts[1]

		// Validasi token hexadecimal.
		if _, err := hex.DecodeString(token); err != nil {
			sendLogoutJSON(
				w,
				http.StatusUnauthorized,
				LogoutResponse{
					Success: false,
					Message: "Token login tidak valid",
				},
			)
			return
		}

		// Hitung hash token.
		hash := sha256.Sum256([]byte(token))
		tokenHash := hex.EncodeToString(hash[:])

		ctx, cancel := contextWithTimeout(r)
		defer cancel()

		// Cabut hanya sesi yang masih aktif.
		result, err := db.ExecContext(
			ctx,
			`UPDATE user_sessions
			 SET revoked_at = UTC_TIMESTAMP()
			 WHERE token_hash = ?
			   AND revoked_at IS NULL
			   AND expires_at > UTC_TIMESTAMP()`,
			tokenHash,
		)

		if err != nil {
			log.Println("Gagal melakukan logout:", err)

			sendLogoutJSON(
				w,
				http.StatusInternalServerError,
				LogoutResponse{
					Success: false,
					Message: "Logout gagal diproses",
				},
			)
			return
		}

		affected, err := result.RowsAffected()

		if err != nil {
			log.Println("Gagal memeriksa hasil logout:", err)

			sendLogoutJSON(
				w,
				http.StatusInternalServerError,
				LogoutResponse{
					Success: false,
					Message: "Logout gagal diproses",
				},
			)
			return
		}

		if affected == 0 {
			sendLogoutJSON(
				w,
				http.StatusUnauthorized,
				LogoutResponse{
					Success: false,
					Message: "Sesi tidak ditemukan atau sudah berakhir",
				},
			)
			return
		}

		sendLogoutJSON(
			w,
			http.StatusOK,
			LogoutResponse{
				Success: true,
				Message: "Logout berhasil",
			},
		)
	}
}

// Pastikan import time tidak diperlukan.
// Waktu sesi diperiksa melalui UTC_TIMESTAMP() di MariaDB.
var _ = time.UTC