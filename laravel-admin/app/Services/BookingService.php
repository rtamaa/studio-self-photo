<?php

namespace App\Services;

use App\Enums\BookingStatus;
use App\Enums\PaymentStatus;
use App\Jobs\SendBookingNotificationJob;
use App\Models\Booking;
use App\Models\BookingLog;
use App\Models\Package;
use App\Models\Room;
use App\Models\StudioBlock;
use Carbon\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;

class BookingService
{
    protected SlotService $slotService;

    public function __construct(SlotService $slotService)
    {
        $this->slotService = $slotService;
    }

    // ==========================================
    // 1. MEMBUAT BOOKING
    // ==========================================

    public function createBooking(array $data): array
    {
        try {
            // Ambil paket beserta ruangan.
            $package = Package::with('room')
                ->findOrFail($data['package_id']);

            $roomId = $package->room_id;
            $duration = (int) $package->duration;
            $price = (int) $package->price;

            // Validasi paket.
            if (
                !$package->is_active ||
                !$roomId ||
                $duration <= 0 ||
                $price <= 0
            ) {
                return [
                    'success' => false,
                    'message' => 'Paket tidak tersedia atau konfigurasinya belum lengkap.',
                ];
            }

            // Pelanggan harus login.
            if (!auth()->check()) {
                return [
                    'success' => false,
                    'message' => 'Silakan login terlebih dahulu.',
                ];
            }

            // Ambil tanggal dan waktu booking.
            $bookingDate = $data['booking_date'];

            $start = Carbon::parse(
                $bookingDate . ' ' . $data['start_time']
            );

            // Jam selesai dihitung otomatis.
            $end = $start->copy()->addMinutes($duration);

            $startTime = $start->format('H:i:s');
            $endTime = $end->format('H:i:s');

            // ==================================
            // VALIDASI JAM OPERASIONAL
            // ==================================

            $opening = Carbon::parse(
                $bookingDate . ' 09:00:00'
            );

            $closing = Carbon::parse(
                $bookingDate . ' 17:00:00'
            );

            if (
                $start->lte(now()) ||
                $start->lt($opening) ||
                $end->gt($closing)
            ) {
                return [
                    'success' => false,
                    'message' => 'Waktu booking tidak tersedia atau berada di luar jam operasional.',
                ];
            }

            // Slot dimulai setiap 20 menit.
            if (
                (int) $start->format('i') % 20 !== 0 ||
                (int) $start->format('s') !== 0
            ) {
                return [
                    'success' => false,
                    'message' => 'Jam mulai harus sesuai interval 20 menit.',
                ];
            }

            // ==================================
            // TRANSAKSI BOOKING
            // ==================================

            $result = DB::transaction(function () use (
                $package,
                $roomId,
                $bookingDate,
                $startTime,
                $endTime,
                $data,
                $price
            ) {
                // Mengunci baris room agar booking
                // dari API dan Livewire dapat diselaraskan.
                Room::query()
                    ->whereKey($roomId)
                    ->lockForUpdate()
                    ->firstOrFail();

                // ==================================
                // PERIKSA BLOK STUDIO
                // ==================================

                $studioBlocked = StudioBlock::query()
                    ->whereDate('date', $bookingDate)
                    ->where(function ($query) use ($roomId) {
                        $query->where('room_id', $roomId)
                            ->orWhereNull('room_id');
                    })
                    ->where('start_time', '<', $endTime)
                    ->where('end_time', '>', $startTime)
                    ->exists();

                if ($studioBlocked) {
                    return [
                        'success' => false,
                        'message' => 'Studio sedang diblokir pada jam tersebut.',
                    ];
                }

                // ==================================
                // PERIKSA BENTROK BOOKING
                // ==================================

                $conflictExists = Booking::query()
                    ->whereDate('booking_date', $bookingDate)
                    ->where('room_id', $roomId)
                    ->whereIn('booking_status', [
                        BookingStatus::PENDING->value,
                        BookingStatus::WAITING_CONFIRMATION->value,
                        BookingStatus::CONFIRMED->value,
                    ])
                    ->where('start_time', '<', $endTime)
                    ->where('end_time', '>', $startTime)
                    ->exists();

                if ($conflictExists) {
                    return [
                        'success' => false,
                        'message' => 'Maaf, jadwal sudah dibooking pelanggan lain.',
                    ];
                }

                // ==================================
                // SIMPAN BOOKING
                // ==================================

                $booking = Booking::create([
                    'user_id' => auth()->id(),
                    'package_id' => $package->id,
                    'room_id' => $roomId,
                    'booking_date' => $bookingDate,
                    'start_time' => $startTime,
                    'end_time' => $endTime,
                    'special_request' => $data['special_request'] ?? null,
                    'booking_status' => BookingStatus::PENDING,
                ]);

                // ==================================
                // BUAT DRAFT PEMBAYARAN
                // ==================================

                $booking->payment()->create([
                    'order_id' => 'ORD-' . $booking->id,
                    'gross_amount' => $price,
                    'status' => PaymentStatus::PENDING,
                ]);

                // ==================================
                // CATAT LOG BOOKING
                // ==================================

                BookingLog::create([
                    'booking_id' => $booking->id,
                    'created_by' => auth()->id(),
                    'action' => 'created',
                    'description' => 'Booking dibuat + payment draft dibuat',
                    'new_data' => [
                        'booking' => $booking->toArray(),
                    ],
                ]);

                return [
                    'success' => true,
                    'message' => 'Booking berhasil dibuat',
                    'booking' => $booking,
                ];
            }, 3);

            // Kirim notifikasi setelah transaksi berhasil.
            if ($result['success']) {
                SendBookingNotificationJob::dispatch(
                    $result['booking']
                )->afterCommit();
            }

            return $result;

        } catch (\Throwable $e) {
            Log::error('Create Booking Error', [
                'message' => $e->getMessage(),
            ]);

            return [
                'success' => false,
                'message' => 'Terjadi kesalahan saat membuat booking',
            ];
        }
    }

    // ==========================================
    // 2. KONFIRMASI BOOKING OLEH ADMIN
    // ==========================================

    public function confirmBooking(Booking $booking): array
    {
        // Konfirmasi booking bukan verifikasi pembayaran.
        // Hanya booking berstatus pending
        // yang dapat dikonfirmasi.

        $updated = Booking::query()
            ->whereKey($booking->id)
            ->where(
                'booking_status',
                BookingStatus::PENDING->value
            )
            ->update([
                'booking_status' => BookingStatus::CONFIRMED->value,
                'updated_at' => now(),
            ]);

        if ($updated !== 1) {
            return [
                'success' => false,
                'message' => 'Booking tidak dapat dikonfirmasi karena status sudah berubah.',
            ];
        }

        $booking->refresh();

        return [
            'success' => true,
            'message' => 'Booking berhasil dikonfirmasi oleh admin.',
        ];
    }

    // ==========================================
    // 3. MEMBATALKAN BOOKING
    // ==========================================

    public function cancelBooking(
        Booking $booking,
        string $reason
    ): array {
        $booking->update([
            'booking_status' => BookingStatus::CANCELLED,
            'cancellation_reason' => $reason,
        ]);

        return [
            'success' => true,
            'message' => 'Booking berhasil dibatalkan',
        ];
    }
}
