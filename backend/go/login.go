package main

import (
	"context"
	"database/sql"
	"encoding/json"
	"errors"
	"io"
	"log"
	"net/http"
	"strings"
	"time"

	"golang.org/x/crypto/bcrypt"
)

// ============================================
// DATA LOGIN DARI FLUTTER / API
// ============================================
type LoginRequest struct {
	Email    string `json:"email"`
	Password string `json:"password"`
}

// ============================================
// DATA PELANGGAN YANG DIKEMBALIKAN
// Format JSON tetap kompatibel dengan Flutter.
// ============================================
type LoginUser struct {
	ID       int64  `json:"id"`
	FullName string `json:"full_name"`
	Email    string `json:"email"`
	WhatsApp string `json:"whatsapp"`
}

// ============================================
// FORMAT RESPONS LOGIN
// ============================================
type LoginResponse struct {
	Success bool          `json:"success"`
	Message string        `json:"message"`
	User    *LoginUser    `json:"user,omitempty"`
	Session *SessionToken `json:"session,omitempty"`
}

// ============================================
// FUNGSI MENGIRIM RESPONS JSON
// ============================================
func sendLoginJSON(
	w http.ResponseWriter,
	status int,
	response LoginResponse,
) {
	w.Header().Set("Content-Type", "application/json")
	w.Header().Set("Cache-Control", "no-store")
	w.WriteHeader(status)

	if err := json.NewEncoder(w).Encode(response); err != nil {
		log.Println("Gagal mengirim respons login:", err)
	}
}

// ============================================
// ENDPOINT POST /api/login
// ============================================
func loginHandler(db *sql.DB) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		var input LoginRequest

		// Batasi ukuran request maksimal 1 MB.
		r.Body = http.MaxBytesReader(w, r.Body, 1024*1024)

		decoder := json.NewDecoder(r.Body)
		decoder.DisallowUnknownFields()

		if err := decoder.Decode(&input); err != nil {
			sendLoginJSON(
				w,
				http.StatusBadRequest,
				LoginResponse{
					Success: false,
					Message: "Data login tidak valid",
				},
			)
			return
		}

		// Pastikan hanya ada satu objek JSON.
		var extra interface{}

		if err := decoder.Decode(&extra); err != io.EOF {
			sendLoginJSON(
				w,
				http.StatusBadRequest,
				LoginResponse{
					Success: false,
					Message: "Format JSON tidak valid",
				},
			)
			return
		}

		// Bersihkan input email.
		email := strings.ToLower(strings.TrimSpace(input.Email))
		password := input.Password

		if email == "" || password == "" {
			sendLoginJSON(
				w,
				http.StatusBadRequest,
				LoginResponse{
					Success: false,
					Message: "Email dan password wajib diisi",
				},
			)
			return
		}

		var user LoginUser
		var passwordHash string
		var phone sql.NullString

		ctx, cancel := contextWithTimeout(r)
		defer cancel()

		// ====================================
		// STRUKTUR DATABASE LARAVEL:
		// name     -> full_name di JSON Flutter
		// phone    -> whatsapp di JSON Flutter
		// password -> hash bcrypt
		// ====================================
		err := db.QueryRowContext(
			ctx,
			`SELECT id, name, email, phone, password
			 FROM users
			 WHERE email = ?
			 LIMIT 1`,
			email,
		).Scan(
			&user.ID,
			&user.FullName,
			&user.Email,
			&phone,
			&passwordHash,
		)

		if errors.Is(err, sql.ErrNoRows) {
			sendLoginJSON(
				w,
				http.StatusUnauthorized,
				LoginResponse{
					Success: false,
					Message: "Email atau password salah",
				},
			)
			return
		}

		if err != nil {
			log.Println("Gagal mencari akun:", err)

			sendLoginJSON(
				w,
				http.StatusInternalServerError,
				LoginResponse{
					Success: false,
					Message: "Login gagal diproses",
				},
			)
			return
		}

		// Laravel mengizinkan phone bernilai NULL.
		// Flutter tetap menerima string.
		if phone.Valid {
			user.WhatsApp = phone.String
		} else {
			user.WhatsApp = ""
		}

		// Verifikasi hash bcrypt.
		err = bcrypt.CompareHashAndPassword(
			[]byte(passwordHash),
			[]byte(password),
		)

		if err != nil {
			sendLoginJSON(
				w,
				http.StatusUnauthorized,
				LoginResponse{
					Success: false,
					Message: "Email atau password salah",
				},
			)
			return
		}

		// Buat sesi Go setelah password cocok.
		session, err := createSession(
			ctx,
			db,
			user.ID,
		)

		if err != nil {
			log.Println("Gagal membuat sesi login:", err)

			sendLoginJSON(
				w,
				http.StatusInternalServerError,
				LoginResponse{
					Success: false,
					Message: "Gagal membuat sesi login",
				},
			)
			return
		}

		sendLoginJSON(
			w,
			http.StatusOK,
			LoginResponse{
				Success: true,
				Message: "Login berhasil",
				User:    &user,
				Session: session,
			},
		)
	}
}

// ============================================
// BATAS WAKTU QUERY DATABASE
// ============================================
func contextWithTimeout(
	r *http.Request,
) (
	context.Context,
	context.CancelFunc,
) {
	return context.WithTimeout(
		r.Context(),
		5*time.Second,
	)
}