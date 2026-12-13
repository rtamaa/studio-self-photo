package main

import (
	"crypto/sha256"
	"database/sql"
	"encoding/hex"
	"encoding/json"
	"errors"
	"log"
	"net/http"
	"strconv"
	"strings"
)

// cancelBookingResponse adalah respons saat pelanggan membatalkan booking.
type cancelBookingResponse struct {
	Success       bool   `json:"success"`
	Message       string `json:"message"`
	BookingID     int64  `json:"booking_id,omitempty"`
	BookingStatus string `json:"booking_status,omitempty"`
}

func sendCancelBookingJSON(w http.ResponseWriter, status int, value cancelBookingResponse) {
	w.Header().Set("Content-Type", "application/json; charset=utf-8")
	w.Header().Set("Cache-Control", "no-store")
	w.WriteHeader(status)
	if err := json.NewEncoder(w).Encode(value); err != nil {
		log.Printf("gagal mengirim respons pembatalan booking: %v", err)
	}
}

// cancelBookingHandler menangani PATCH /api/bookings/{id}/cancel.
// Hanya pemilik booking dengan status pending yang boleh membatalkannya.
func cancelBookingHandler(db *sql.DB) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		respond := func(status int, ok bool, message string, bookingID int64, bookingStatus string) {
			sendCancelBookingJSON(w, status, cancelBookingResponse{
				Success: ok, Message: message,
				BookingID: bookingID, BookingStatus: bookingStatus,
			})
		}

		// 1. Periksa Bearer Token dengan cara yang sama seperti API login/booking.
		parts := strings.Fields(r.Header.Get("Authorization"))
		if len(parts) != 2 || !strings.EqualFold(parts[0], "Bearer") || len(parts[1]) != 64 {
			respond(http.StatusUnauthorized, false, "Silakan login terlebih dahulu", 0, "")
			return
		}
		if _, err := hex.DecodeString(parts[1]); err != nil {
			respond(http.StatusUnauthorized, false, "Token login tidak valid", 0, "")
			return
		}
		hash := sha256.Sum256([]byte(parts[1]))
		tokenHash := hex.EncodeToString(hash[:])

		var userID int64
		err := db.QueryRowContext(r.Context(), `
			SELECT s.user_id
			FROM user_sessions s
			JOIN users u ON u.id = s.user_id
			WHERE s.token_hash = ?
			  AND s.revoked_at IS NULL
			  AND s.expires_at > UTC_TIMESTAMP()
			LIMIT 1`, tokenHash).Scan(&userID)
		if errors.Is(err, sql.ErrNoRows) {
			respond(http.StatusUnauthorized, false, "Sesi login tidak aktif atau sudah kedaluwarsa", 0, "")
			return
		}
		if err != nil {
			log.Printf("gagal memeriksa sesi pembatalan: %v", err)
			respond(http.StatusInternalServerError, false, "Gagal memeriksa sesi login", 0, "")
			return
		}

		// 2. ID booking hanya diterima dari path dan harus positif.
		bookingID, err := strconv.ParseInt(r.PathValue("id"), 10, 64)
		if err != nil || bookingID <= 0 {
			respond(http.StatusBadRequest, false, "ID booking tidak valid", 0, "")
			return
		}

		// 3. UPDATE bersyarat bersifat atomik, mencegah dua pembatalan sukses.
		// user_id berasal dari sesi yang telah diverifikasi (bukan dari body).
		// Status confirmed/waiting_confirmation/draft tidak boleh dibatalkan pelanggan.
		result, err := db.ExecContext(r.Context(), `
			UPDATE bookings
			SET booking_status = 'cancelled',
			    cancellation_reason = 'Dibatalkan oleh pelanggan',
			    updated_at = UTC_TIMESTAMP()
			WHERE id = ?
			  AND user_id = ?
			  AND deleted_at IS NULL
			  AND booking_status = 'pending'`, bookingID, userID)
		if err != nil {
			log.Printf("gagal membatalkan booking %d: %v", bookingID, err)
			respond(http.StatusInternalServerError, false, "Gagal membatalkan booking", 0, "")
			return
		}
		affected, err := result.RowsAffected()
		if err != nil {
			log.Printf("gagal membaca hasil pembatalan: %v", err)
			respond(http.StatusInternalServerError, false, "Hasil pembatalan tidak dapat dipastikan, periksa riwayat", 0, "")
			return
		}
		if affected == 1 {
			respond(http.StatusOK, true, "Booking berhasil dibatalkan", bookingID, "cancelled")
			return
		}

		// 4. Bedakan booking tidak ditemukan dan status tidak dapat dibatalkan.
		// Booking orang lain selalu ditampilkan sebagai 404 demi privasi.
		var status string
		err = db.QueryRowContext(r.Context(), `
			SELECT booking_status FROM bookings
			WHERE id = ? AND user_id = ? AND deleted_at IS NULL
			LIMIT 1`, bookingID, userID).Scan(&status)
		if errors.Is(err, sql.ErrNoRows) {
			respond(http.StatusNotFound, false, "Booking tidak ditemukan", 0, "")
			return
		}
		if err != nil {
			log.Printf("gagal memeriksa status pembatalan: %v", err)
			respond(http.StatusInternalServerError, false, "Gagal memeriksa status booking", 0, "")
			return
		}
		respond(http.StatusConflict, false, "Booking dengan status "+status+" tidak dapat dibatalkan", bookingID, status)
	}
}