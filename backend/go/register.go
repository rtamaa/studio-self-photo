package main

import (
	"database/sql"
	"encoding/json"
	"errors"
	"io"
	"log"
	"net/http"
	"regexp"
	"strings"
	"unicode/utf8"

	"github.com/go-sql-driver/mysql"
	"golang.org/x/crypto/bcrypt"
)

// ============================================
// DATA REGISTRASI DARI FLUTTER
// ============================================
type RegisterRequest struct {
	FullName string `json:"full_name"`
	Email    string `json:"email"`
	WhatsApp string `json:"whatsapp"`
	Password string `json:"password"`
}

// ============================================
// RESPONS REGISTRASI
// ============================================
type RegisterResponse struct {
	Success bool   `json:"success"`
	Message string `json:"message"`
	UserID  int64  `json:"user_id,omitempty"`
}

// ============================================
// FUNGSI MENGIRIM RESPONS JSON
// ============================================
func sendRegisterJSON(
	w http.ResponseWriter,
	status int,
	response RegisterResponse,
) {
	w.Header().Set("Content-Type", "application/json")
	w.Header().Set("Cache-Control", "no-store")
	w.WriteHeader(status)

	if err := json.NewEncoder(w).Encode(response); err != nil {
		log.Println("Gagal mengirim respons registrasi:", err)
	}
}

// ============================================
// ENDPOINT POST /api/register
// ============================================
func registerHandler(db *sql.DB) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {

		var input RegisterRequest

		// Batasi ukuran request maksimal 1 MB.
		r.Body = http.MaxBytesReader(
			w,
			r.Body,
			1024*1024,
		)

		decoder := json.NewDecoder(r.Body)
		decoder.DisallowUnknownFields()

		if err := decoder.Decode(&input); err != nil {
			sendRegisterJSON(
				w,
				http.StatusBadRequest,
				RegisterResponse{
					Success: false,
					Message: "Data registrasi tidak valid",
				},
			)
			return
		}

		// Hanya menerima satu objek JSON.
		var extra interface{}

		if err := decoder.Decode(&extra); err != io.EOF {
			sendRegisterJSON(
				w,
				http.StatusBadRequest,
				RegisterResponse{
					Success: false,
					Message: "Format JSON tidak valid",
				},
			)
			return
		}

		// ====================================
		// BERSIHKAN DATA INPUT
		// ====================================
		input.FullName = strings.TrimSpace(input.FullName)

		input.Email = strings.ToLower(
			strings.TrimSpace(input.Email),
		)

		input.WhatsApp = strings.TrimSpace(input.WhatsApp)

		// ====================================
		// VALIDASI NAMA
		// ====================================
		nameLength := utf8.RuneCountInString(input.FullName)

		if nameLength < 2 || nameLength > 100 {
			sendRegisterJSON(
				w,
				http.StatusBadRequest,
				RegisterResponse{
					Success: false,
					Message: "Nama harus 2 sampai 100 karakter",
				},
			)
			return
		}

		// ====================================
		// VALIDASI EMAIL
		// ====================================
		emailPattern := regexp.MustCompile(
			`^[^@\s]+@[^@\s]+\.[^@\s]+$`,
		)

		if len(input.Email) > 191 ||
			!emailPattern.MatchString(input.Email) {

			sendRegisterJSON(
				w,
				http.StatusBadRequest,
				RegisterResponse{
					Success: false,
					Message: "Format email tidak valid",
				},
			)
			return
		}

		// ====================================
		// VALIDASI NOMOR WHATSAPP
		// ====================================
		phone := strings.ReplaceAll(input.WhatsApp, " ", "")
		phone = strings.ReplaceAll(phone, "-", "")

		phonePattern := regexp.MustCompile(
			`^\+?[0-9]{9,15}$`,
		)

		if !phonePattern.MatchString(phone) {
			sendRegisterJSON(
				w,
				http.StatusBadRequest,
				RegisterResponse{
					Success: false,
					Message: "Nomor WhatsApp tidak valid",
				},
			)
			return
		}

		// ====================================
		// VALIDASI PASSWORD
		// ====================================
		password := input.Password

		hasLetter := regexp.MustCompile(`[A-Za-z]`).
			MatchString(password)

		hasNumber := regexp.MustCompile(`[0-9]`).
			MatchString(password)

		hasSymbol := regexp.MustCompile(`[^A-Za-z0-9]`).
			MatchString(password)

		if utf8.RuneCountInString(password) < 8 ||
			!hasLetter ||
			!hasNumber ||
			!hasSymbol {

			sendRegisterJSON(
				w,
				http.StatusBadRequest,
				RegisterResponse{
					Success: false,
					Message: "Password minimal 8 karakter dan harus mengandung huruf, angka, serta simbol",
				},
			)
			return
		}

		// bcrypt membatasi password maksimal 72 byte.
		if len([]byte(password)) > 72 {
			sendRegisterJSON(
				w,
				http.StatusBadRequest,
				RegisterResponse{
					Success: false,
					Message: "Password terlalu panjang",
				},
			)
			return
		}

		// ====================================
		// HASH PASSWORD DENGAN BCRYPT
		// ====================================
		passwordHash, err := bcrypt.GenerateFromPassword(
			[]byte(password),
			bcrypt.DefaultCost,
		)

		if err != nil {
			log.Println("Gagal membuat hash:", err)

			sendRegisterJSON(
				w,
				http.StatusInternalServerError,
				RegisterResponse{
					Success: false,
					Message: "Registrasi gagal diproses",
				},
			)
			return
		}

		// ====================================
		// SIMPAN KE DATABASE LARAVEL FOTOSTUDIO
		//
		// name     = full_name dari Flutter
		// phone    = whatsapp dari Flutter
		// password = hash bcrypt
		//
		// ID diberikan otomatis oleh MariaDB.
		// ====================================
		result, err := db.ExecContext(
			r.Context(),
			`INSERT INTO users
				(name, email, phone, password, created_at, updated_at)
			 VALUES (?, ?, ?, ?, NOW(), NOW())`,
			input.FullName,
			input.Email,
			phone,
			string(passwordHash),
		)

		if err != nil {
			var mysqlError *mysql.MySQLError

			if errors.As(err, &mysqlError) &&
				mysqlError.Number == 1062 {

				sendRegisterJSON(
					w,
					http.StatusConflict,
					RegisterResponse{
						Success: false,
						Message: "Email sudah terdaftar",
					},
				)
				return
			}

			log.Println("Gagal menyimpan akun:", err)

			sendRegisterJSON(
				w,
				http.StatusInternalServerError,
				RegisterResponse{
					Success: false,
					Message: "Gagal menyimpan akun",
				},
			)
			return
		}

		userID, err := result.LastInsertId()

		if err != nil {
			log.Println("Gagal membaca ID pengguna:", err)

			sendRegisterJSON(
				w,
				http.StatusInternalServerError,
				RegisterResponse{
					Success: false,
					Message: "Akun tersimpan, tetapi respons gagal diproses",
				},
			)
			return
		}

		// ====================================
		// REGISTRASI BERHASIL
		// ====================================
		sendRegisterJSON(
			w,
			http.StatusCreated,
			RegisterResponse{
				Success: true,
				Message: "Registrasi berhasil",
				UserID:  userID,
			},
		)
	}
}