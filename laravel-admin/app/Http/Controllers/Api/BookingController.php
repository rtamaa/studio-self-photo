<?php

namespace App\Http\Controllers\Api;

use App\Enums\BookingStatus;
use App\Enums\PaymentStatus;
use App\Http\Controllers\Controller;
use App\Http\Requests\Api\StoreBookingRequest;
use App\Http\Resources\BookingResource;
use App\Models\Booking;
use App\Models\BookingLog;
use App\Models\Package;
use App\Models\Room;
use App\Models\StudioBlock;
use BackedEnum;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class BookingController extends Controller
{
    // ==========================================
    // 1. RIWAYAT BOOKING PELANGGAN
    // GET /api/bookings
    // ==========================================

    public function index(Request $request): JsonResponse
    {
        $bookings = Booking::query()
            ->with(['package.room', 'payment'])
            ->where('user_id', $request->user()->id)
            ->latest()
            ->get();

        $data = $bookings->map(function ($booking) {
            return $this->formatBookingHistory($booking);
        });

        return response()->json([
            'success' => true,
            'message' => 'Riwayat booking berhasil diambil',
            'bookings' => $data,
        ], 200);
    }

    // ==========================================
    // 2. RIWAYAT BOOKING ADMIN
    // GET /api/admin/bookings
    // ==========================================

    public function adminIndex(Request $request)
    {
        if (!$this->isAdmin($request->user())) {
            return response()->json([
                'success' => false,
                'message' => 'Akses ditolak',
            ], 403);
        }

        $bookings = Booking::query()
            ->with(['user', 'package'])
            ->latest()
            ->paginate(10);

        return BookingResource::collection($bookings);
    }

    // ==========================================
    // 3. DETAIL BOOKING
    // GET /api/bookings/{booking}
    // ==========================================

    public function show(
        Request $request,
        Booking $booking
    ): JsonResponse {
        if (
            (int) $booking->user_id !== (int) $request->user()->id
            && !$this->isAdmin($request->user())
        ) {
            return response()->json([
                'success' => false,
                'message' => 'Kamu tidak memiliki akses ke booking ini',
            ], 403);
        }

        $booking->load([
            'user',
            'package.room',
            'payment',
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Detail booking berhasil diambil',
            'data' => new BookingResource($booking),
            'booking' => $this->formatBookingHistory($booking),
        ], 200);
    }

    // ==========================================
    // 4. MEMBUAT BOOKING
    // POST /api/bookings
    // ==========================================

    public function store(
        StoreBookingRequest $request
    ): JsonResponse {
        $validated = $request->validated();

        // Ambil paket dari database
        $package = Package::query()
            ->findOrFail($validated['package_id']);

        $roomId = $package->room_id;
        $duration = (int) $package->duration;
        $price = (int) $package->price;

        // Paket harus memiliki room dan durasi valid
        if (!$roomId || $duration <= 0 || $price <= 0) {
            throw ValidationException::withMessages([
                'package_id' =>
                    'Konfigurasi paket belum lengkap.',
            ]);
        }

        if (
            !$package->is_active
        ) {
            throw ValidationException::withMessages([
                'package_id' =>
                    'Paket sedang tidak tersedia.',
            ]);
        }

        // Tanggal dan waktu dari Flutter
        $bookingDate = $validated['booking_date'];
        $startTime = $this->normalizeTime(
            $validated['start_time']
        );

        // Hitung waktu selesai berdasarkan durasi paket
        $start = Carbon::createFromFormat(
            'Y-m-d H:i:s',
            $bookingDate . ' ' . $startTime
        );

        $end = $start->copy()->addMinutes($duration);

        $endTime = $end->format('H:i:s');

        // Jam operasional studio: 09.00 - 17.00
        $opening = Carbon::parse(
            $bookingDate . ' 09:00:00'
        );

        $closing = Carbon::parse(
            $bookingDate . ' 17:00:00'
        );

        if ($start->lt($opening) || $end->gt($closing)) {
            throw ValidationException::withMessages([
                'start_time' =>
                    'Booking harus berada dalam jam operasional 09.00–17.00.',
            ]);
        }

        // Tidak boleh memesan waktu yang sudah berlalu
        if ($start->lte(now())) {
            throw ValidationException::withMessages([
                'start_time' =>
                    'Waktu booking harus berada di masa depan.',
            ]);
        }

        // Jam mulai mengikuti interval slot 20 menit
        if (
            (int) $start->format('i') % 20 !== 0
            || (int) $start->format('s') !== 0
        ) {
            throw ValidationException::withMessages([
                'start_time' =>
                    'Jam mulai harus sesuai interval slot 20 menit.',
            ]);
        }

        // Gunakan transaksi untuk booking dan payment
        $booking = DB::transaction(function () use (
            $request,
            $package,
            $roomId,
            $bookingDate,
            $startTime,
            $endTime,
            $validated,
            $price
        ) {
            // Kunci baris room untuk menyelaraskan
            // pembuatan booking pada room yang sama.
            Room::query()
                ->whereKey($roomId)
                ->lockForUpdate()
                ->firstOrFail();

            // Periksa studio block yang bertabrakan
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
                throw ValidationException::withMessages([
                    'start_time' =>
                        'Jadwal sedang diblokir oleh studio.',
                ]);
            }

            // Periksa seluruh interval waktu, bukan hanya
            // jam mulai atau paket yang sama.
            $slotAlreadyBooked = Booking::query()
                ->whereDate('booking_date', $bookingDate)
                ->where('room_id', $roomId)
                ->whereIn(
                    'booking_status',
                    $this->activeBookingStatuses()
                )
                ->where('start_time', '<', $endTime)
                ->where('end_time', '>', $startTime)
                ->exists();

            if ($slotAlreadyBooked) {
                throw ValidationException::withMessages([
                    'start_time' =>
                        'Slot sudah dibooking pelanggan lain.',
                ]);
            }

            // Buat booking
            $created = Booking::query()->create([
                'user_id' => $request->user()->id,
                'package_id' => $package->id,
                'room_id' => $roomId,
                'booking_date' => $bookingDate,
                'start_time' => $startTime,
                'end_time' => $endTime,
                'special_request' =>
                    $validated['special_request'] ?? null,
                'booking_status' => BookingStatus::PENDING,
            ]);

            // Buat draft pembayaran tanpa Midtrans
            $created->payment()->create([
                'order_id' => 'ORD-' . $created->id,
                'gross_amount' => $price,
                'status' => PaymentStatus::PENDING,
            ]);

            // Catat aktivitas booking
            BookingLog::create([
                'booking_id' => $created->id,
                'created_by' => $request->user()->id,
                'action' => 'created',
                'description' =>
                    'Booking dan draft pembayaran dibuat melalui Laravel API',
                'new_data' => [
                    'booking' => $created->toArray(),
                ],
            ]);

            return $created;
        });

        // Ambil data paket dan pembayaran terbaru
        $booking->load([
            'package.room',
            'payment',
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Booking berhasil dibuat',
            'booking' => [
                'id' => $booking->id,
                'package_id' => $booking->package_id,
                'room_id' => $booking->room_id,
                'date' => $booking->booking_date->format('Y-m-d'),
                'start_time' => $this->formatTime(
                    $booking->start_time
                ),
                'end_time' => $this->formatTime(
                    $booking->end_time
                ),
                'booking_status' => $this->enumValue(
                    $booking->booking_status
                ),
                'special_request' =>
                    $booking->special_request ?? '',
                'order_id' =>
                    $booking->payment?->order_id ?? '',
                'gross_amount' =>
                    (int) ($booking->payment?->gross_amount ?? 0),
            ],
        ], 201);
    }

    // ==========================================
    // 5. MEMBATALKAN BOOKING
    // PATCH /api/bookings/{booking}/cancel
    // ==========================================

    public function cancel(
        Request $request,
        Booking $booking
    ): JsonResponse {
        // Pastikan booking milik pelanggan
        if (
            (int) $booking->user_id !== (int) $request->user()->id
        ) {
            return response()->json([
                'success' => false,
                'message' =>
                    'Kamu tidak memiliki akses untuk membatalkan booking ini.',
            ], 403);
        }

        $validated = $request->validate([
            'cancellation_reason' => [
                'nullable',
                'string',
                'max:500',
            ],
        ]);

        $result = DB::transaction(function () use (
            $booking,
            $validated
        ) {
            // Kunci booking agar status tidak berubah
            // secara bersamaan ketika pembatalan diproses.
            $lockedBooking = Booking::query()
                ->whereKey($booking->id)
                ->lockForUpdate()
                ->firstOrFail();

            if (
                $lockedBooking->booking_status
                    !== BookingStatus::PENDING
            ) {
                return [
                    'success' => false,
                    'message' =>
                        'Booking hanya bisa dibatalkan jika masih pending.',
                    'status' => 422,
                ];
            }

            $lockedBooking->update([
                'booking_status' =>
                    BookingStatus::CANCELLED,
                'cancellation_reason' =>
                    $validated['cancellation_reason']
                    ?? 'Dibatalkan oleh pelanggan.',
            ]);

            return [
                'success' => true,
                'message' => 'Booking berhasil dibatalkan',
                'status' => 200,
                'booking_id' => $lockedBooking->id,
                'booking_status' => 'cancelled',
            ];
        });

        return response()->json([
            'success' => $result['success'],
            'message' => $result['message'],
            'booking_id' => $result['booking_id'] ?? null,
            'booking_status' =>
                $result['booking_status'] ?? null,
        ], $result['status']);
    }

    // ==========================================
    // 6. FORMAT RIWAYAT SESUAI FLUTTER
    // ==========================================

    private function formatBookingHistory(
        Booking $booking
    ): array {
        return [
            'id' => $booking->id,
            'package_id' => $booking->package_id,
            'package_name' =>
                $booking->package?->name ?? '',
            'room_id' => $booking->room_id,
            'room_name' =>
                $booking->package?->room?->name ?? '',
            'booking_date' =>
                $booking->booking_date?->format('Y-m-d'),
            'start_time' =>
                $this->formatTime($booking->start_time),
            'end_time' =>
                $this->formatTime($booking->end_time),
            'booking_status' =>
                $this->enumValue($booking->booking_status),
            'special_request' =>
                $booking->special_request ?? '',
            'price' =>
                (int) ($booking->payment?->gross_amount
                    ?? $booking->package?->price
                    ?? 0),
            'created_at' =>
                $booking->created_at?->format('Y-m-d H:i:s'),
        ];
    }

    // ==========================================
    // 7. FORMAT JAM
    // ==========================================

    private function normalizeTime(string $time): string
    {
        return strlen($time) === 5
            ? $time . ':00'
            : $time;
    }

    private function formatTime($time): string
    {
        return substr((string) $time, 0, 5);
    }

    // ==========================================
    // 8. STATUS BOOKING AKTIF
    // ==========================================

    private function activeBookingStatuses(): array
    {
        return [
            BookingStatus::PENDING->value,
            BookingStatus::WAITING_CONFIRMATION->value,
            BookingStatus::CONFIRMED->value,
        ];
    }

    private function enumValue($value): mixed
    {
        return $value instanceof BackedEnum
            ? $value->value
            : $value;
    }

    // ==========================================
    // 9. PERIKSA ROLE ADMIN
    // ==========================================

    private function isAdmin($user): bool
    {
        if (!$user) {
            return false;
        }

        if (method_exists($user, 'hasRole')) {
            return $user->hasRole('admin');
        }

        return ($user->role ?? null) === 'admin';
    }
}
