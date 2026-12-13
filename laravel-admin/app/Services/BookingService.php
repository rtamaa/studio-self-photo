<?php

namespace App\Services;

use App\Jobs\SendBookingNotificationJob;
use App\Models\Booking;
use App\Models\Package;
use App\Models\StudioBlock;
use App\Enums\BookingStatus;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Carbon\Carbon;
use App\Models\BookingLog;
use App\Enums\PaymentStatus;

class BookingService
{
    protected SlotService $slotService;

    public function __construct(SlotService $slotService)
    {
        $this->slotService = $slotService;
    }

    public function createBooking(array $data): array
    {
        $package = Package::with('room')->findOrFail($data['package_id']);
        $roomId = $package->room_id;

        $endTime = Carbon::parse(
            $data['booking_date'] . ' ' . $data['start_time']
        )->addMinutes($package->duration);

        // CEK STUDIO BLOCK
        $studioBlocked = StudioBlock::query()
            ->whereDate('date', $data['booking_date'])
            ->where('room_id', $roomId)
            ->where(function ($query) use ($data, $endTime) {
                $query
                    ->where('start_time', '<', $endTime->format('H:i:s'))
                    ->where('end_time', '>', $data['start_time']);
            })
            ->exists();

        if ($studioBlocked) {
            return [
                'success' => false,
                'message' => 'Studio sedang diblokir pada jam tersebut.',
            ];
        }

        // CEK KONFLIK BOOKING
        $conflictExists = Booking::where('booking_date', $data['booking_date'])
            ->where('start_time', $data['start_time'])
            ->where('package_id', $package->id)
            ->where('room_id', $roomId)
            ->whereIn('booking_status', [
                BookingStatus::PENDING,
                BookingStatus::CONFIRMED,
            ])
            ->exists();

        if ($conflictExists) {
            return [
                'success' => false,
                'message' => 'Slot sudah dipakai untuk package ini!',
            ];
        }

        DB::beginTransaction();

        // FINAL STUDIO BLOCK CHECK
        if (
            StudioBlock::query()
                ->whereDate('date', $data['booking_date'])
                ->where('room_id', $roomId)
                ->where(function ($query) use ($data, $endTime) {
                    $query
                        ->where('start_time', '<', $endTime->format('H:i:s'))
                        ->where('end_time', '>', $data['start_time']);
                })
                ->lockForUpdate()
                ->exists()
        ) {
            DB::rollBack();

            return [
                'success' => false,
                'message' => 'Studio sedang diblokir pada jam tersebut.',
            ];
        }

        try {
            // LOCKING (ANTI RACE CONDITION)
            if (
                Booking::where('booking_date', $data['booking_date'])
                    ->where('start_time', $data['start_time'])
                    ->where('package_id', $package->id)
                    ->where('room_id', $roomId)
                    ->whereIn('booking_status', [
                        BookingStatus::PENDING,
                        BookingStatus::CONFIRMED,
                    ])
                    ->lockForUpdate()
                    ->exists()
            ) {
                DB::rollBack();

                return [
                    'success' => false,
                    'message' => 'Maaf, slot baru saja diambil user lain.',
                ];
            }

            // CREATE BOOKING
            $booking = Booking::create([
                'user_id'         => auth()->id(),
                'package_id'      => $package->id,
                'room_id'         => $roomId,
                'booking_date'    => $data['booking_date'],
                'start_time'      => $data['start_time'],
                'end_time'        => $endTime->format('H:i:s'),
                'special_request' => $data['special_request'] ?? null,
                'booking_status'  => BookingStatus::PENDING,
            ]);

            SendBookingNotificationJob::dispatch($booking);

            if (!$booking->payment()->exists()) {
                $booking->payment()->create([
                    'order_id'     => 'ORD-' . $booking->id,
                    'gross_amount' => $package->price,
                    'status'       => PaymentStatus::PENDING,
                ]);
            }

            BookingLog::create([
                'booking_id' => $booking->id,
                'created_by' => auth()->id(),
                'action' => 'created',
                'description' => 'Booking dibuat + payment draft dibuat',
                'new_data' => [
                    'booking' => $booking->toArray(),
                ],
            ]);

            DB::commit();

            return [
                'success' => true,
                'message' => 'Booking berhasil dibuat',
                'booking' => $booking,
            ];
        } catch (\Throwable $e) {
            DB::rollBack();

            Log::error('Create Booking Error', [
                'message' => $e->getMessage(),
            ]);

            return [
                'success' => false,
                'message' => 'Terjadi kesalahan saat membuat booking',
            ];
        }
    }

    // KONFIRMASI BOOKING OLEH ADMIN, BUKAN VERIFIKASI PEMBAYARAN
    public function confirmBooking(Booking $booking): array
    {
        $updated = Booking::query()
            ->whereKey($booking->id)
            ->where('booking_status', BookingStatus::PENDING->value)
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

    public function cancelBooking(Booking $booking, string $reason): array
    {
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
