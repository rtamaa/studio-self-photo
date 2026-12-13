package main

import (
	"crypto/sha256"
	"database/sql"
	"encoding/hex"
	"encoding/json"
	"log"
	"net/http"
	"strings"
)

// MyBooking adalah data riwayat yang boleh dilihat pelanggan.
type MyBooking struct {
	ID             int64  `json:"id"`
	PackageID      int64  `json:"package_id"`
	PackageName    string `json:"package_name"`
	RoomID         *int64 `json:"room_id"`
	RoomName       string `json:"room_name"`
	BookingDate    string `json:"booking_date"`
	StartTime      string `json:"start_time"`
	EndTime        string `json:"end_time"`
	BookingStatus  string `json:"booking_status"`
	SpecialRequest string `json:"special_request"`
	Price          int64  `json:"price"`
	CreatedAt      string `json:"created_at"`
}

type myBookingsResponse struct {
	Success  bool        `json:"success"`
	Message  string      `json:"message"`
	Bookings []MyBooking `json:"bookings"`
}

func myBookingsHandler(db *sql.DB) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json; charset=utf-8")
		w.Header().Set("Cache-Control", "no-store")

		respond := func(status int, success bool, message string, bookings []MyBooking) {
			w.WriteHeader(status)
			if err := json.NewEncoder(w).Encode(myBookingsResponse{
				Success: success, Message: message, Bookings: bookings,
			}); err != nil {
				log.Println("Gagal mengirim JSON my-bookings:", err)
			}
		}

		// Token raw tidak disimpan di DB; hanya SHA-256-nya.
		parts := strings.Fields(r.Header.Get("Authorization"))
		if len(parts) != 2 || !strings.EqualFold(parts[0], "Bearer") ||
			len(parts[1]) != 64 {
			respond(http.StatusUnauthorized, false, "Silakan login terlebih dahulu", nil)
			return
		}
		if _, err := hex.DecodeString(parts[1]); err != nil {
			respond(http.StatusUnauthorized, false, "Token login tidak valid", nil)
			return
		}

		hash := sha256.Sum256([]byte(parts[1]))
		tokenHash := hex.EncodeToString(hash[:])
		ctx := r.Context()

		var userID int64
		err := db.QueryRowContext(ctx, `
			SELECT s.user_id
			FROM user_sessions s
			JOIN users u ON u.id = s.user_id
			WHERE s.token_hash = ?
			  AND s.revoked_at IS NULL
			  AND s.expires_at > UTC_TIMESTAMP()
			LIMIT 1
		`, tokenHash).Scan(&userID)

		if err == sql.ErrNoRows {
			respond(http.StatusUnauthorized, false, "Sesi login tidak valid atau sudah kedaluwarsa", nil)
			return
		}
		if err != nil {
			log.Println("Gagal memvalidasi sesi riwayat booking:", err)
			respond(http.StatusInternalServerError, false, "Gagal memeriksa sesi login", nil)
			return
		}

		// Semua hasil dibatasi ke user_id dari sesi, bukan dari query parameter.
		rows, err := db.QueryContext(ctx, `
			SELECT
				b.id,
				b.package_id,
				p.name,
				b.room_id,
				COALESCE(r.name, ''),
				DATE_FORMAT(b.booking_date, '%Y-%m-%d'),
				TIME_FORMAT(b.start_time, '%H:%i'),
				TIME_FORMAT(b.end_time, '%H:%i'),
				b.booking_status,
				COALESCE(b.special_request, ''),
				p.price,
				COALESCE(DATE_FORMAT(b.created_at, '%Y-%m-%d %H:%i:%s'), '')
			FROM bookings b
			JOIN packages p ON p.id = b.package_id
			LEFT JOIN rooms r ON r.id = b.room_id
			WHERE b.user_id = ?
			  AND b.deleted_at IS NULL
			ORDER BY b.booking_date DESC, b.start_time DESC, b.id DESC
		`, userID)
		if err != nil {
			log.Println("Gagal membaca riwayat booking:", err)
			respond(http.StatusInternalServerError, false, "Gagal mengambil riwayat booking", nil)
			return
		}
		defer rows.Close()

		bookings := make([]MyBooking, 0)
		for rows.Next() {
			var booking MyBooking
			var roomID sql.NullInt64
			if err := rows.Scan(
				&booking.ID, &booking.PackageID, &booking.PackageName,
				&roomID, &booking.RoomName, &booking.BookingDate,
				&booking.StartTime, &booking.EndTime, &booking.BookingStatus,
				&booking.SpecialRequest, &booking.Price, &booking.CreatedAt,
			); err != nil {
				log.Println("Gagal membaca baris riwayat booking:", err)
				respond(http.StatusInternalServerError, false, "Gagal membaca data riwayat booking", nil)
				return
			}
			if roomID.Valid {
				id := roomID.Int64
				booking.RoomID = &id
			}
			bookings = append(bookings, booking)
		}
		if err := rows.Err(); err != nil {
			log.Println("Gagal menyelesaikan query riwayat booking:", err)
			respond(http.StatusInternalServerError, false, "Gagal mengambil riwayat booking", nil)
			return
		}

		respond(http.StatusOK, true, "Riwayat booking berhasil diambil", bookings)
	}
}