package main

import (
	"context"
	"database/sql"
	"encoding/json"
	"log"
	"net/http"
	"strconv"
	"time"
)

// ============================================
// MODEL SLOT JADWAL
// ============================================
type AvailabilitySlot struct {
	StartTime string `json:"start_time"`
	EndTime   string `json:"end_time"`
	Available bool   `json:"available"`
	Reason    string `json:"reason"`
}

// ============================================
// RESPONS API KETERSEDIAAN
// ============================================
type AvailabilityResponse struct {
	Success   bool               `json:"success"`
	Message   string             `json:"message"`
	PackageID int64              `json:"package_id"`
	Date      string             `json:"date"`
	RoomID    int64              `json:"room_id"`
	Duration  int                `json:"duration"`
	Slots     []AvailabilitySlot `json:"slots"`
}

// ============================================
// KIRIM ERROR JSON
// ============================================
func availabilityError(
	w http.ResponseWriter,
	status int,
	message string,
) {
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(status)

	_ = json.NewEncoder(w).Encode(
		map[string]interface{}{
			"success": false,
			"message": message,
		},
	)
}

// ============================================
// GET /api/booking-availability
//
// Contoh:
// ?package_id=1&date=2026-12-20
// ============================================
func availabilityHandler(db *sql.DB) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Cache-Control", "no-store")

		// =====================================
		// VALIDASI PACKAGE ID
		// =====================================
		packageID, err := strconv.ParseInt(
			r.URL.Query().Get("package_id"),
			10,
			64,
		)

		if err != nil || packageID <= 0 {
			availabilityError(
				w,
				http.StatusBadRequest,
				"ID paket tidak valid",
			)
			return
		}

		// =====================================
		// VALIDASI TANGGAL
		// =====================================
		dateText := r.URL.Query().Get("date")

		wib := time.FixedZone("WIB", 7*60*60)

		selectedDate, err := time.ParseInLocation(
			"2006-01-02",
			dateText,
			wib,
		)

		if err != nil ||
			selectedDate.Format("2006-01-02") != dateText {
			availabilityError(
				w,
				http.StatusBadRequest,
				"Format tanggal harus YYYY-MM-DD",
			)
			return
		}

		now := time.Now().In(wib)

		today := time.Date(
			now.Year(),
			now.Month(),
			now.Day(),
			0, 0, 0, 0,
			wib,
		)

		if selectedDate.Before(today) {
			availabilityError(
				w,
				http.StatusBadRequest,
				"Tanggal booking tidak boleh lewat",
			)
			return
		}

		ctx, cancel := context.WithTimeout(
			r.Context(),
			5*time.Second,
		)
		defer cancel()

		// =====================================
		// AMBIL DURASI DAN RUANGAN PAKET
		// =====================================
		var duration int
		var roomID sql.NullInt64

		err = db.QueryRowContext(
			ctx,
			`SELECT duration, room_id
			 FROM packages
			 WHERE id = ? AND is_active = 1`,
			packageID,
		).Scan(&duration, &roomID)

		if err == sql.ErrNoRows {
			availabilityError(
				w,
				http.StatusNotFound,
				"Paket tidak ditemukan",
			)
			return
		}

		if err != nil {
			log.Println("Gagal membaca paket:", err)
			availabilityError(
				w,
				http.StatusInternalServerError,
				"Gagal membaca data paket",
			)
			return
		}

		if !roomID.Valid || duration <= 0 || duration > 360 {
			availabilityError(
				w,
				http.StatusUnprocessableEntity,
				"Paket belum memiliki jadwal ruangan yang valid",
			)
			return
		}

		// =====================================
		// JAM SESUAI TAMPILAN FLUTTER
		// =====================================
		hours := []int{10, 11, 12, 13, 14, 15}

		slots := make([]AvailabilitySlot, 0, len(hours))

		for _, hour := range hours {
			start := time.Date(
				selectedDate.Year(),
				selectedDate.Month(),
				selectedDate.Day(),
				hour, 0, 0, 0,
				wib,
			)

			end := start.Add(
				time.Duration(duration) * time.Minute,
			)

			slot := AvailabilitySlot{
				StartTime: start.Format("15:04"),
				EndTime:   end.Format("15:04"),
				Available: true,
				Reason:    "",
			}

			// Slot yang sudah lewat tidak tersedia.
			if !start.After(now) {
				slot.Available = false
				slot.Reason = "Waktu sudah lewat"

				slots = append(slots, slot)
				continue
			}

			startSQL := start.Format("15:04:05")
			endSQL := end.Format("15:04:05")

			// =================================
			// PERIKSA BOOKING AKTIF
			// =================================
			var hasBooking int

			err = db.QueryRowContext(
				ctx,
				`SELECT EXISTS(
					SELECT 1
					FROM bookings
					WHERE room_id = ?
					  AND booking_date = ?
					  AND deleted_at IS NULL
					  AND booking_status IN (
						'pending',
						'waiting_confirmation',
						'confirmed'
					  )
					  AND start_time < ?
					  AND end_time > ?
				)`,
				roomID.Int64,
				dateText,
				endSQL,
				startSQL,
			).Scan(&hasBooking)

			if err != nil {
				log.Println("Gagal cek booking:", err)
				availabilityError(
					w,
					http.StatusInternalServerError,
					"Gagal memeriksa booking",
				)
				return
			}

			if hasBooking == 1 {
				slot.Available = false
				slot.Reason = "Sudah dipesan"

				slots = append(slots, slot)
				continue
			}

			// =================================
			// PERIKSA STUDIO BLOCKS
			// =================================
			var hasBlock int

			err = db.QueryRowContext(
				ctx,
				`SELECT EXISTS(
					SELECT 1
					FROM studio_blocks
					WHERE date = ?
					  AND (
						room_id = ?
						OR room_id IS NULL
					  )
					  AND start_time < ?
					  AND end_time > ?
				)`,
				dateText,
				roomID.Int64,
				endSQL,
				startSQL,
			).Scan(&hasBlock)

			if err != nil {
				log.Println("Gagal cek blokir:", err)
				availabilityError(
					w,
					http.StatusInternalServerError,
					"Gagal memeriksa jadwal studio",
				)
				return
			}

			if hasBlock == 1 {
				slot.Available = false
				slot.Reason = "Studio tidak tersedia"
			}

			slots = append(slots, slot)
		}

		// =====================================
		// KIRIM RESPONS
		// =====================================
		w.Header().Set(
			"Content-Type",
			"application/json",
		)

		_ = json.NewEncoder(w).Encode(
			AvailabilityResponse{
				Success:   true,
				Message:   "Ketersediaan jadwal berhasil diambil",
				PackageID: packageID,
				Date:      dateText,
				RoomID:    roomID.Int64,
				Duration:  duration,
				Slots:     slots,
			},
		)
	}
}
