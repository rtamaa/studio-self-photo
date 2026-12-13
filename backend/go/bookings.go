package main

import (
    "crypto/sha256"
    "database/sql"
    "encoding/hex"
    "encoding/json"
    "errors"
    "fmt"
    "io"
    "log"
    "net/http"
    "strings"
    "time"
)

// createBookingRequest adalah data JSON yang dikirim Flutter.
type createBookingRequest struct {
    PackageID      int64  `json:"package_id"`
    Date           string `json:"date"`
    StartTime      string `json:"start_time"`
    SpecialRequest string `json:"special_request"`
}

type createdBooking struct {
    ID             int64  `json:"id"`
    PackageID      int64  `json:"package_id"`
    RoomID         int64  `json:"room_id"`
    Date           string `json:"date"`
    StartTime      string `json:"start_time"`
    EndTime        string `json:"end_time"`
    Status         string `json:"booking_status"`
    SpecialRequest string `json:"special_request"`
    OrderID        string `json:"order_id"`
    GrossAmount    int64  `json:"gross_amount"`
}

type createBookingResponse struct {
    Success bool            `json:"success"`
    Message string          `json:"message"`
    Booking *createdBooking `json:"booking,omitempty"`
}

func sendCreateBookingJSON(w http.ResponseWriter, status int, ok bool, message string, booking *createdBooking) {
    w.Header().Set("Content-Type", "application/json; charset=utf-8")
    w.Header().Set("Cache-Control", "no-store")
    w.WriteHeader(status)
    if err := json.NewEncoder(w).Encode(createBookingResponse{
        Success: ok, Message: message, Booking: booking,
    }); err != nil {
        log.Printf("gagal mengirim respons booking: %v", err)
    }
}

func createBookingHandler(db *sql.DB) http.HandlerFunc {
    return func(w http.ResponseWriter, r *http.Request) {
        // 1. Validasi sesi login. Token tidak pernah disimpan dalam bentuk asli.
        parts := strings.Fields(r.Header.Get("Authorization"))
        if len(parts) != 2 || !strings.EqualFold(parts[0], "Bearer") || len(parts[1]) != 64 {
            sendCreateBookingJSON(w, http.StatusUnauthorized, false, "Silakan login terlebih dahulu", nil)
            return
        }
        rawToken := parts[1]
        for _, c := range rawToken {
            if !((c >= '0' && c <= '9') || (c >= 'a' && c <= 'f') || (c >= 'A' && c <= 'F')) {
                sendCreateBookingJSON(w, http.StatusUnauthorized, false, "Token login tidak valid", nil)
                return
            }
        }
        hash := sha256.Sum256([]byte(rawToken))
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
            sendCreateBookingJSON(w, http.StatusUnauthorized, false, "Sesi login tidak aktif atau sudah kedaluwarsa", nil)
            return
        }
        if err != nil {
            log.Printf("gagal memeriksa sesi booking: %v", err)
            sendCreateBookingJSON(w, http.StatusInternalServerError, false, "Gagal memeriksa sesi login", nil)
            return
        }

        // 2. Baca JSON dengan batas ukuran untuk mencegah request terlalu besar.
        if contentType := r.Header.Get("Content-Type"); !strings.HasPrefix(strings.ToLower(contentType), "application/json") {
            sendCreateBookingJSON(w, http.StatusUnsupportedMediaType, false, "Content-Type harus application/json", nil)
            return
        }
        r.Body = http.MaxBytesReader(w, r.Body, 16*1024)
        defer r.Body.Close()
        decoder := json.NewDecoder(r.Body)
        decoder.DisallowUnknownFields()
        var req createBookingRequest
        if err := decoder.Decode(&req); err != nil {
            sendCreateBookingJSON(w, http.StatusBadRequest, false, "Format JSON booking tidak valid", nil)
            return
        }
        var extra any
        if err := decoder.Decode(&extra); !errors.Is(err, io.EOF) {
            sendCreateBookingJSON(w, http.StatusBadRequest, false, "Body hanya boleh berisi satu objek JSON", nil)
            return
        }

        // 3. Validasi tanggal dan jam persis mengikuti slot pada endpoint availability.
        if req.PackageID <= 0 {
            sendCreateBookingJSON(w, http.StatusBadRequest, false, "Paket tidak valid", nil)
            return
        }
        date, err := time.Parse("2006-01-02", req.Date)
        if err != nil || date.Format("2006-01-02") != req.Date {
            sendCreateBookingJSON(w, http.StatusBadRequest, false, "Tanggal harus berformat YYYY-MM-DD", nil)
            return
        }
        startTime := strings.TrimSpace(req.StartTime)
        startTime = strings.ReplaceAll(startTime, ".", ":")
        if len(startTime) != 5 || startTime[2] != ':' {
            sendCreateBookingJSON(w, http.StatusBadRequest, false, "Format jam harus HH:MM", nil)
            return
        }
        parsedTime, err := time.Parse("15:04", startTime)
        if err != nil || parsedTime.Format("15:04") != startTime || parsedTime.Minute() != 0 || parsedTime.Hour() < 10 || parsedTime.Hour() > 15 {
            sendCreateBookingJSON(w, http.StatusBadRequest, false, "Jam harus salah satu dari 10:00 hingga 15:00 setiap satu jam", nil)
            return
        }
        requestText := strings.TrimSpace(req.SpecialRequest)
        if len([]rune(requestText)) > 500 {
            sendCreateBookingJSON(w, http.StatusBadRequest, false, "Permintaan khusus maksimal 500 karakter", nil)
            return
        }
        wib := time.FixedZone("WIB", 7*60*60)
        now := time.Now().In(wib)
        startAt := time.Date(date.Year(), date.Month(), date.Day(), parsedTime.Hour(), 0, 0, 0, wib)
        if !startAt.After(now) {
            sendCreateBookingJSON(w, http.StatusBadRequest, false, "Pilih jadwal yang belum lewat", nil)
            return
        }

        // 4. Baca paket aktif, harga, dan ruangan yang terkait.
        var duration int
        var packagePrice int64
        var roomID sql.NullInt64
        err = db.QueryRowContext(r.Context(), `
            SELECT duration, room_id, price FROM packages
            WHERE id = ? AND is_active = 1 LIMIT 1`, req.PackageID).Scan(&duration, &roomID, &packagePrice)
        if errors.Is(err, sql.ErrNoRows) || (err == nil && (!roomID.Valid || roomID.Int64 <= 0 || duration <= 0 || packagePrice <= 0)) {
            sendCreateBookingJSON(w, http.StatusBadRequest, false, "Paket tidak tersedia atau informasi paket tidak lengkap", nil)
            return
        }
        if err != nil {
            log.Printf("gagal membaca paket booking: %v", err)
            sendCreateBookingJSON(w, http.StatusInternalServerError, false, "Gagal mengambil informasi paket", nil)
            return
        }
        endAt := startAt.Add(time.Duration(duration) * time.Minute)
        startSQL := startAt.Format("15:04:05")
        endSQL := endAt.Format("15:04:05")
        if endAt.Day() != startAt.Day() {
            sendCreateBookingJSON(w, http.StatusBadRequest, false, "Durasi paket melewati hari yang dipilih", nil)
            return
        }

        // 5. Transaksi READ COMMITTED + FOR UPDATE pada baris ruangan.
        // Booking dan payment draft WAJIB berhasil bersama atau rollback bersama.
        // Semua writer booking harus memakai penguncian ruangan yang sama.
        tx, err := db.BeginTx(r.Context(), &sql.TxOptions{Isolation: sql.LevelReadCommitted})
        if err != nil {
            log.Printf("gagal memulai transaksi booking: %v", err)
            sendCreateBookingJSON(w, http.StatusInternalServerError, false, "Gagal memulai booking", nil)
            return
        }
        defer tx.Rollback()

        var lockedRoomID int64
        err = tx.QueryRowContext(r.Context(), `SELECT id FROM rooms WHERE id = ? FOR UPDATE`, roomID.Int64).Scan(&lockedRoomID)
        if errors.Is(err, sql.ErrNoRows) {
            sendCreateBookingJSON(w, http.StatusConflict, false, "Ruangan untuk paket ini tidak ditemukan", nil)
            return
        }
        if err != nil {
            log.Printf("gagal mengunci ruangan booking: %v", err)
            sendCreateBookingJSON(w, http.StatusInternalServerError, false, "Gagal memeriksa ruangan", nil)
            return
        }

        // Pastikan paket masih aktif, harga sama, dan masih ditautkan ke ruangan yang dikunci.
        var stillActive int
        err = tx.QueryRowContext(r.Context(), `
            SELECT COUNT(*) FROM packages
            WHERE id = ? AND is_active = 1 AND room_id = ? AND duration = ? AND price = ?`,
            req.PackageID, lockedRoomID, duration, packagePrice).Scan(&stillActive)
        if err != nil || stillActive != 1 {
            sendCreateBookingJSON(w, http.StatusConflict, false, "Informasi paket berubah, silakan perbarui jadwal", nil)
            return
        }

        // 6. Cek apakah ada booking berstatus aktif yang waktunya bertabrakan.
        var conflicts int
        err = tx.QueryRowContext(r.Context(), `
            SELECT COUNT(*) FROM bookings
            WHERE room_id = ? AND booking_date = ? AND deleted_at IS NULL
              AND booking_status IN ('pending', 'waiting_confirmation', 'confirmed')
              AND start_time < ? AND end_time > ?`,
            lockedRoomID, req.Date, endSQL, startSQL).Scan(&conflicts)
        if err != nil {
            log.Printf("gagal memeriksa bentrok booking: %v", err)
            sendCreateBookingJSON(w, http.StatusInternalServerError, false, "Gagal memeriksa jadwal booking", nil)
            return
        }
        if conflicts > 0 {
            sendCreateBookingJSON(w, http.StatusConflict, false, "Jadwal baru saja terisi, silakan pilih jam lain", nil)
            return
        }

        // 7. Cek blokir studio pada tanggal yang sama, termasuk blokir semua ruangan.
        // Sama seperti availability.go, aturan berulang (is_recurring) perlu
        // dikembangkan terpisah sebelum fitur jadwal berulang dipakai.
        var blocks int
        err = tx.QueryRowContext(r.Context(), `
            SELECT COUNT(*) FROM studio_blocks
            WHERE date = ? AND (room_id = ? OR room_id IS NULL)
              AND start_time < ? AND end_time > ?`,
            req.Date, lockedRoomID, endSQL, startSQL).Scan(&blocks)
        if err != nil {
            log.Printf("gagal memeriksa blokir studio: %v", err)
            sendCreateBookingJSON(w, http.StatusInternalServerError, false, "Gagal memeriksa jadwal studio", nil)
            return
        }
        if blocks > 0 {
            sendCreateBookingJSON(w, http.StatusConflict, false, "Studio sedang diblokir pada jam tersebut", nil)
            return
        }

        // 8. Simpan booking dengan status pending.
        result, err := tx.ExecContext(r.Context(), `
            INSERT INTO bookings
            (user_id, package_id, room_id, booking_date, start_time, end_time,
             special_request, booking_status, created_at, updated_at)
            VALUES (?, ?, ?, ?, ?, ?, ?, 'pending', UTC_TIMESTAMP(), UTC_TIMESTAMP())`,
            userID, req.PackageID, lockedRoomID, req.Date, startSQL, endSQL, requestText)
        if err != nil {
            log.Printf("gagal menyimpan booking: %v", err)
            sendCreateBookingJSON(w, http.StatusInternalServerError, false, "Gagal menyimpan booking", nil)
            return
        }
        bookingID, err := result.LastInsertId()
        if err != nil {
            log.Printf("gagal membaca ID booking: %v", err)
            sendCreateBookingJSON(w, http.StatusInternalServerError, false, "Gagal membaca ID booking", nil)
            return
        }

        // 9. Buat payment draft untuk transfer bank manual, dalam TRANSAKSI YANG SAMA.
        // Status pending BUKAN berarti pelanggan sudah mentransfer.
        // Bukti transfer dikirim melalui WhatsApp admin, tidak diunggah ke backend.
        orderID := fmt.Sprintf("ORD-%d", bookingID)
        _, err = tx.ExecContext(r.Context(), `
            INSERT INTO payments
            (booking_id, order_id, payment_type, gross_amount, status,
             paid_at, created_at, updated_at)
            VALUES (?, ?, 'bank_transfer', ?, 'pending',
                    NULL, UTC_TIMESTAMP(), UTC_TIMESTAMP())`,
            bookingID, orderID, packagePrice)
        if err != nil {
            log.Printf("gagal membuat payment draft untuk booking %d: %v", bookingID, err)
            sendCreateBookingJSON(w, http.StatusInternalServerError, false, "Gagal membuat data pembayaran; booking tidak disimpan", nil)
            return // defer tx.Rollback() membatalkan INSERT bookings juga.
        }

        // 10. Commit hanya setelah booking dan payment draft tersimpan bersama.
        if err := tx.Commit(); err != nil {
            log.Printf("gagal commit booking dan payment: %v", err)
            sendCreateBookingJSON(w, http.StatusInternalServerError, false, "Status penyimpanan belum dapat dipastikan, cek riwayat sebelum mencoba lagi", nil)
            return
        }

        // Struktur respons booking tetap kompatibel dengan Flutter yang sudah berjalan.
        sendCreateBookingJSON(w, http.StatusCreated, true, "Booking berhasil dibuat dan menunggu pembayaran", &createdBooking{
            ID: bookingID, PackageID: req.PackageID, RoomID: lockedRoomID,
            Date: req.Date, StartTime: startAt.Format("15:04"), EndTime: endAt.Format("15:04"),
            Status: "pending", SpecialRequest: requestText,
            OrderID: orderID, GrossAmount: packagePrice,
        })
    }
}