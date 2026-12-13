<?php

namespace App\Http\Controllers\Api;

use App\Enums\BookingStatus;
use App\Http\Controllers\Controller;
use App\Http\Requests\Api\StoreBookingRequest;
use App\Http\Resources\BookingResource;
use App\Models\Booking;
use App\Models\Package;
use App\Models\StudioBlock;
use BackedEnum;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class BookingController extends Controller
{
    public function index(Request $request)
    {
        $bookings = Booking::query()
            ->with(['package'])
            ->where('user_id', $request->user()->id)
            ->latest()
            ->paginate(10);

        return BookingResource::collection($bookings);
    }

    public function adminIndex(Request $request)
    {
        if (! $this->isAdmin($request->user())) {
            return response()->json([
                'message' => 'Akses ditolak.',
            ], 403);
        }

        $bookings = Booking::query()
            ->with(['user', 'package'])
            ->latest()
            ->paginate(10);

        return BookingResource::collection($bookings);
    }

    public function show(Request $request, Booking $booking): JsonResponse
    {
        if (
            $booking->user_id !== $request->user()->id &&
            ! $this->isAdmin($request->user())
        ) {
            return response()->json([
                'message' => 'Kamu tidak punya akses ke booking ini.',
            ], 403);
        }

        $booking->load(['user', 'package']);

        return response()->json([
            'message' => 'Detail booking berhasil diambil.',
            'data' => new BookingResource($booking),
        ]);
    }

    // =========================================================
    // 🔥 FINAL STORE (MULTI ROOM + SLOT ENGINE + ANTI BENTROK)
    // =========================================================
    public function store(StoreBookingRequest $request): JsonResponse
    {
        $validated = $request->validated();

        $startTime = $this->normalizeTime($validated['start_time']);
        $endTime = $this->normalizeTime($validated['end_time']);

        if ($endTime <= $startTime) {
            throw ValidationException::withMessages([
                'end_time' => 'Jam selesai harus lebih besar dari jam mulai.',
            ]);
        }

        $package = Package::query()->findOrFail($validated['package_id']);

        /*
        --------------------------------------------------
        🔥 MULTI ROOM SUPPORT
        --------------------------------------------------
        */
        $roomId = $package->room_id ?? null;

        /*
        --------------------------------------------------
        🔥 STUDIO BLOCK CHECK (LEVEL 0)
        --------------------------------------------------
        */
        $studioBlocked = StudioBlock::query()
            ->whereDate('date', $validated['booking_date'])
            ->where('room_id', $roomId)
            ->where(function ($query) use ($startTime, $endTime) {
                $query
                    ->where('start_time', '<', $endTime)
                    ->where('end_time', '>', $startTime);
            })
            ->exists();

        if ($studioBlocked) {
            throw ValidationException::withMessages([
                'start_time' => 'Jadwal tersebut sedang diblokir oleh studio.',
            ]);
        }

        /*
        --------------------------------------------------
        🔥 SLOT ENGINE CHECK (LEVEL 1)
        --------------------------------------------------
        */
        $slotService = app(\App\Services\SlotService::class);

        $slotValid = $slotService->isSlotAvailable(
            $validated['booking_date'],
            $startTime,
            $roomId
        );

        if (! $slotValid) {
            throw ValidationException::withMessages([
                'start_time' => 'Slot tidak tersedia (Slot Engine detect conflict).',
            ]);
        }

        $booking = DB::transaction(function () use (
            $request,
            $validated,
            $startTime,
            $endTime,
            $package,
            $roomId
        ) {
            /*
            --------------------------------------------------
            🔥 FINAL STUDIO BLOCK CHECK
            --------------------------------------------------
            */
            $studioBlocked = StudioBlock::query()
                ->whereDate('date', $validated['booking_date'])
                ->where('room_id', $roomId)
                ->where(function ($query) use ($startTime, $endTime) {
                    $query
                        ->where('start_time', '<', $endTime)
                        ->where('end_time', '>', $startTime);
                })
                ->lockForUpdate()
                ->exists();

            if ($studioBlocked) {
                throw ValidationException::withMessages([
                    'start_time' => 'Jadwal sedang diblokir oleh studio.',
                ]);
            }

            /*
            --------------------------------------------------
            🔥 FINAL OVERLAP CHECK (LEVEL 2 SAFETY)
            --------------------------------------------------
            */
            $slotAlreadyBooked = Booking::query()
                ->whereDate('booking_date', $validated['booking_date'])
                ->where('room_id', $roomId)
                ->whereIn('booking_status', $this->activeBookingStatuses())
                ->where(function ($query) use ($startTime, $endTime) {
                    $query
                        ->where('start_time', '<', $endTime)
                        ->where('end_time', '>', $startTime);
                })
                ->lockForUpdate()
                ->exists();

            if ($slotAlreadyBooked) {
                throw ValidationException::withMessages([
                    'start_time' => 'Slot sudah dibooking pada jam tersebut.',
                ]);
            }

            return Booking::query()->create([
                'user_id' => $request->user()->id,
                'package_id' => $package->id,

                /*
                --------------------------------------------------
                🔥 ROOM SAVED (MULTI ROOM SYSTEM)
                --------------------------------------------------
                */
                'room_id' => $roomId,

                'booking_date' => $validated['booking_date'],
                'start_time' => $startTime,
                'end_time' => $endTime,
                'special_request' => $validated['special_request'] ?? null,
                'booking_status' => BookingStatus::PENDING,
            ]);
        });

        $booking->load(['user', 'package']);

        return response()->json([
            'message' => 'Booking berhasil dibuat.',
            'data' => new BookingResource($booking),
        ], 201);
    }

    public function cancel(Request $request, Booking $booking): JsonResponse
    {
        if ($booking->user_id !== $request->user()->id) {
            return response()->json([
                'message' => 'Kamu tidak punya akses untuk membatalkan booking ini.',
            ], 403);
        }

        if ($booking->booking_status === BookingStatus::CANCELLED) {
            return response()->json([
                'message' => 'Booking ini sudah dibatalkan.',
            ], 422);
        }

        if ($booking->booking_status !== BookingStatus::PENDING) {
            return response()->json([
                'message' => 'Booking hanya bisa dibatalkan jika masih pending.',
            ], 422);
        }

        $validated = $request->validate([
            'cancellation_reason' => ['nullable', 'string', 'max:500'],
        ]);

        $booking->update([
            'booking_status' => BookingStatus::CANCELLED,
            'cancellation_reason' => $validated['cancellation_reason'] ?? 'Dibatalkan oleh customer.',
        ]);

        $booking->load(['user', 'package']);

        return response()->json([
            'message' => 'Booking berhasil dibatalkan.',
            'data' => new BookingResource($booking),
        ]);
    }

    // =========================================================
    // HELPERS (TIDAK DIUBAH)
    // =========================================================
    private function normalizeTime(string $time): string
    {
        return strlen($time) === 5 ? $time . ':00' : $time;
    }

    private function activeBookingStatuses(): array
    {
        return [
            $this->enumValue(BookingStatus::PENDING),
            $this->enumValue(BookingStatus::CONFIRMED),
        ];
    }

    private function enumValue($value): mixed
    {
        return $value instanceof BackedEnum ? $value->value : $value;
    }

    private function isAdmin($user): bool
    {
        if (! $user) {
            return false;
        }

        if (method_exists($user, 'hasRole')) {
            return $user->hasRole('admin');
        }

        return ($user->role ?? null) === 'admin';
    }
}