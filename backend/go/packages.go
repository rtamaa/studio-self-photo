package main

import (
	"context"
	"database/sql"
	"encoding/json"
	"log"
	"net/http"
	"time"
)

// ============================================
// MODEL DATA PAKET FOTO
// ============================================
type PhotoPackage struct {
	ID               int64  `json:"id"`
	Name             string `json:"name"`
	Slug             string `json:"slug"`
	Description      string `json:"description"`
	ShortDescription string `json:"short_description"`
	Duration         int    `json:"duration"`
	Price            int    `json:"price"`
	MaxPeople        int    `json:"max_people"`
	RoomID           int64  `json:"room_id"`
	RoomName         string `json:"room_name"`
	IsPopular        bool   `json:"is_popular"`
}

// ============================================
// RESPONS API DAFTAR PAKET
// ============================================
type PackagesResponse struct {
	Success  bool           `json:"success"`
	Message  string         `json:"message"`
	Packages []PhotoPackage `json:"packages"`
}

// ============================================
// GET /api/packages
// ============================================
func packagesHandler(db *sql.DB) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {

		w.Header().Set(
			"Content-Type",
			"application/json",
		)

		w.Header().Set(
			"Cache-Control",
			"no-store",
		)

		// =====================================
		// BATASI WAKTU QUERY DATABASE
		// =====================================
		ctx, cancel := context.WithTimeout(
			r.Context(),
			5*time.Second,
		)
		defer cancel()

		// =====================================
		// AMBIL PAKET YANG AKTIF
		// =====================================
		rows, err := db.QueryContext(
			ctx,
			`SELECT
				p.id,
				p.name,
				p.slug,
				p.description,
				COALESCE(p.short_description, ''),
				p.duration,
				p.price,
				p.max_people,
				COALESCE(p.room_id, 0),
				COALESCE(r.name, ''),
				p.is_popular
			FROM packages p
			LEFT JOIN rooms r
				ON r.id = p.room_id
			WHERE p.is_active = 1
			ORDER BY p.sort_order ASC, p.id ASC`,
		)

		if err != nil {
			log.Println(
				"Gagal mengambil daftar paket:",
				err,
			)

			http.Error(
				w,
				`{"success":false,"message":"Gagal mengambil paket foto"}`,
				http.StatusInternalServerError,
			)
			return
		}
		defer rows.Close()

		packages := make([]PhotoPackage, 0)

		// =====================================
		// BACA HASIL QUERY
		// =====================================
		for rows.Next() {
			var item PhotoPackage
			var popular bool

			err := rows.Scan(
				&item.ID,
				&item.Name,
				&item.Slug,
				&item.Description,
				&item.ShortDescription,
				&item.Duration,
				&item.Price,
				&item.MaxPeople,
				&item.RoomID,
				&item.RoomName,
				&popular,
			)

			if err != nil {
				log.Println(
					"Gagal membaca data paket:",
					err,
				)

				http.Error(
					w,
					`{"success":false,"message":"Gagal membaca data paket"}`,
					http.StatusInternalServerError,
				)
				return
			}

			item.IsPopular = popular

			packages = append(packages, item)
		}

		if err := rows.Err(); err != nil {
			log.Println(
				"Gagal memproses daftar paket:",
				err,
			)

			http.Error(
				w,
				`{"success":false,"message":"Gagal memproses data paket"}`,
				http.StatusInternalServerError,
			)
			return
		}

		// =====================================
		// KIRIM DAFTAR PAKET KE FLUTTER
		// =====================================
		w.WriteHeader(http.StatusOK)

		if err := json.NewEncoder(w).Encode(
			PackagesResponse{
				Success:  true,
				Message:  "Daftar paket berhasil diambil",
				Packages: packages,
			},
		); err != nil {
			log.Println(
				"Gagal mengirim daftar paket:",
				err,
			)
		}
	}
}
