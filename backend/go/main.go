package main

import (
	"context"
	"database/sql"
	"encoding/json"
	"errors"
	"log"
	"net/http"
	"os"
	"time"

	"github.com/go-sql-driver/mysql"
)

// ============================================
// FORMAT RESPONS API
// ============================================
type Response struct {
	Success bool   `json:"success"`
	Message string `json:"message"`
	Service string `json:"service"`
}

// ============================================
// FUNGSI MENGIRIM JSON
// ============================================
func writeJSON(
	w http.ResponseWriter,
	status int,
	data Response,
) {
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(status)

	if err := json.NewEncoder(w).Encode(data); err != nil {
		log.Println("Gagal mengirim JSON:", err)
	}
}

// ============================================
// KONEKSI KE DATABASE MARIADB
// ============================================
func connectDatabase() (*sql.DB, error) {

	// Password database berasal dari environment variable.
	password := os.Getenv("DB_PASSWORD")

	if password == "" {
		return nil, errors.New(
			"DB_PASSWORD belum diatur",
		)
	}

	// ========================================
	// ALAMAT DATABASE
	// ========================================
	dbHost := os.Getenv("DB_HOST")
	dbPort := os.Getenv("DB_PORT")

	if dbHost == "" {
		dbHost = "127.0.0.1"
	}

	if dbPort == "" {
		dbPort = "3307"
	}

	// ========================================
	// USERNAME DATABASE
	// ========================================
	dbUser := os.Getenv("DB_USER")

	if dbUser == "" {
		dbUser = "studio_go"
	}

	// ========================================
	// NAMA DATABASE
	// ========================================
	dbName := os.Getenv("DB_NAME")

	if dbName == "" {
		dbName = "studio_self_photo"
	}

	// ========================================
	// KONFIGURASI MARIADB
	// ========================================
	config := mysql.NewConfig()

	config.User = dbUser
	config.Passwd = password
	config.Net = "tcp"
	config.Addr = dbHost + ":" + dbPort
	config.DBName = dbName
	config.ParseTime = true

	// Konsisten dengan waktu token sesi.
	config.Loc = time.UTC

	// ========================================
	// MEMBUAT KONEKSI DATABASE
	// ========================================
	db, err := sql.Open(
		"mysql",
		config.FormatDSN(),
	)

	if err != nil {
		return nil, err
	}

	// ========================================
	// PENGATURAN CONNECTION POOL
	// ========================================
	db.SetMaxOpenConns(10)
	db.SetMaxIdleConns(5)
	db.SetConnMaxLifetime(3 * time.Minute)

	// ========================================
	// PERIKSA KONEKSI DATABASE
	// ========================================
	ctx, cancel := context.WithTimeout(
		context.Background(),
		5*time.Second,
	)
	defer cancel()

	if err := db.PingContext(ctx); err != nil {
		_ = db.Close()
		return nil, err
	}

	return db, nil
}

// ============================================
// MENJALANKAN SERVER GO
// ============================================
func main() {

	log.Println("===================================")
	log.Println(" STUDIO SELF-PHOTO - GO BACKEND")
	log.Println("===================================")

	// ========================================
	// HUBUNGKAN GO KE MARIADB
	// ========================================
	db, err := connectDatabase()

	if err != nil {
		log.Fatal(
			"Gagal terhubung ke MariaDB: ",
			err,
		)
	}

	defer db.Close()

	dbHost := os.Getenv("DB_HOST")
	dbPort := os.Getenv("DB_PORT")
	dbName := os.Getenv("DB_NAME")

	if dbHost == "" {
		dbHost = "127.0.0.1"
	}

	if dbPort == "" {
		dbPort = "3307"
	}

	if dbName == "" {
		dbName = "studio_self_photo"
	}

	log.Println("Koneksi MariaDB berhasil!")
	log.Println("Database:", dbName)
	log.Println("Host MariaDB:", dbHost)
	log.Println("Port MariaDB:", dbPort)

	// ========================================
	// ROUTER REST API
	// ========================================
	mux := http.NewServeMux()

	// ========================================
	// 1. API REGISTRASI PELANGGAN
	// POST /api/register
	// ========================================
	mux.HandleFunc(
		"POST /api/register",
		registerHandler(db),
	)

	// ========================================
	// 2. API LOGIN PELANGGAN
	// POST /api/login
	// ========================================
	mux.HandleFunc(
		"POST /api/login",
		loginHandler(db),
	)

	// ========================================
	// 3. API AMBIL PROFIL PELANGGAN
	// GET /api/me
	// ========================================
	mux.HandleFunc(
		"GET /api/me",
		meHandler(db),
	)

	// ========================================
	// 4. API UPDATE PROFIL PELANGGAN
	// PUT /api/me
	// ========================================
	mux.HandleFunc(
		"PUT /api/me",
		updateProfileHandler(db),
	)

	// ========================================
	// 5. API LOGOUT PELANGGAN
	// POST /api/logout
	// ========================================
	mux.HandleFunc(
		"POST /api/logout",
		logoutHandler(db),
	)

	// ========================================
	// 6. API GANTI PASSWORD PELANGGAN
	// PUT /api/password
	// ========================================
	mux.HandleFunc(
		"PUT /api/password",
		changePasswordHandler(db),
	)

	// ========================================
	// 7. API DAFTAR PAKET FOTO
	// GET /api/packages
	// ========================================
	mux.HandleFunc(
		"GET /api/packages",
		packagesHandler(db),
	)

	// ========================================
	// 8. API KETERSEDIAAN JADWAL BOOKING
	// GET /api/booking-availability
	//
	// TAHAP 9.14.5
	// ========================================
	mux.HandleFunc(
		"GET /api/booking-availability",
		availabilityHandler(db),
	)

	// ========================================
	// 9. API MEMBUAT BOOKING PELANGGAN
	// POST /api/bookings
	//
	// ENDPOINT BARU TAHAP 9.14.7
	// ========================================
	mux.HandleFunc(
		"POST /api/bookings",
		createBookingHandler(db),
	)

	// ========================================
	// 10. API RIWAYAT BOOKING PELANGGAN
	// GET /api/my-bookings
	// TAHAP 9.14.9
	// ========================================
	mux.HandleFunc(
		"GET /api/my-bookings",
		myBookingsHandler(db),
	)

	// ========================================
	// 11. API BATALKAN BOOKING PELANGGAN
	// PATCH /api/bookings/{id}/cancel
	// TAHAP 9.14.10
	// ========================================
	mux.HandleFunc(
		"PATCH /api/bookings/{id}/cancel",
		cancelBookingHandler(db),
	)

	// ========================================
	// 12. API PENGATURAN PEMBAYARAN MANUAL
	// GET /api/payment-settings
	// TAHAP 9.14.14.9.4
	// ========================================
	mux.HandleFunc(
		"GET /api/payment-settings",
		paymentSettingsHandler(db),
	)

	// ========================================
	// 11. ENDPOINT UTAMA
	// GET /
	// ========================================
	mux.HandleFunc(
		"GET /",
		func(w http.ResponseWriter, r *http.Request) {

			writeJSON(
				w,
				http.StatusOK,
				Response{
					Success: true,
					Message: "Selamat datang di API Studio Self-Photo!",
					Service: "Go Backend",
				},
			)
		},
	)

	// ========================================
	// 12. CEK SERVER GO
	// GET /api/health
	// ========================================
	mux.HandleFunc(
		"GET /api/health",
		func(w http.ResponseWriter, r *http.Request) {

			writeJSON(
				w,
				http.StatusOK,
				Response{
					Success: true,
					Message: "Server Go berjalan dengan baik",
					Service: "Studio Self-Photo",
				},
			)
		},
	)

	// ========================================
	// 13. CEK KONEKSI DATABASE
	// GET /api/db-health
	// ========================================
	mux.HandleFunc(
		"GET /api/db-health",
		func(w http.ResponseWriter, r *http.Request) {

			ctx, cancel := context.WithTimeout(
				r.Context(),
				5*time.Second,
			)
			defer cancel()

			// Periksa koneksi MariaDB.
			if err := db.PingContext(ctx); err != nil {

				log.Println(
					"Koneksi MariaDB gagal:",
					err,
				)

				writeJSON(
					w,
					http.StatusServiceUnavailable,
					Response{
						Success: false,
						Message: "Koneksi MariaDB tidak tersedia",
						Service: "MariaDB",
					},
				)
				return
			}

			// Periksa tabel users.
			var jumlahPelanggan int

			err := db.QueryRowContext(
				ctx,
				"SELECT COUNT(*) FROM users",
			).Scan(&jumlahPelanggan)

			if err != nil {

				log.Println(
					"Gagal membaca tabel users:",
					err,
				)

				writeJSON(
					w,
					http.StatusServiceUnavailable,
					Response{
						Success: false,
						Message: "Tabel users belum dapat diakses",
						Service: "MariaDB",
					},
				)
				return
			}

			log.Printf(
				"Database aktif. Jumlah pelanggan: %d",
				jumlahPelanggan,
			)

			writeJSON(
				w,
				http.StatusOK,
				Response{
					Success: true,
					Message: "MariaDB terhubung dan tabel users bisa dibaca",
					Service: "Studio Self-Photo Database",
				},
			)
		},
	)

	// ========================================
	// KONFIGURASI SERVER
	// ========================================
	server := &http.Server{
		Addr:              "0.0.0.0:8080",
		Handler:           mux,
		ReadHeaderTimeout: 5 * time.Second,
	}

	log.Println("===================================")
	log.Println("Server Go siap dijalankan")
	log.Println("http://localhost:8080")
	log.Println("===================================")

	log.Println("Health check:")
	log.Println("http://localhost:8080/api/health")

	log.Println("Database check:")
	log.Println("http://localhost:8080/api/db-health")

	log.Println("Packages:")
	log.Println("http://localhost:8080/api/packages")

	log.Println("Booking availability:")
	log.Println("http://localhost:8080/api/booking-availability")

	log.Println("Create booking:")
	log.Println("POST http://localhost:8080/api/bookings")
	log.Println("My bookings:")
	log.Println("GET http://localhost:8080/api/my-bookings")

	log.Println("Cancel booking:")
	log.Println("PATCH http://localhost:8080/api/bookings/{id}/cancel")

	log.Println("Payment settings:")
	log.Println("GET http://localhost:8080/api/payment-settings")

	// ========================================
	// JALANKAN SERVER
	// ========================================
	if err := server.ListenAndServe(); err != nil &&
		!errors.Is(err, http.ErrServerClosed) {

		log.Fatal("Server berhenti: ", err)
	}
}
