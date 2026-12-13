<?php

namespace App\Services;

use App\Models\Booking;
use App\Models\StudioBlock;
use App\Enums\BookingStatus;
use Carbon\Carbon;

class SlotService
{
    public function generateTimeSlots(string $date): array
    {
        $start = Carbon::parse($date . ' 09:00:00');
        $end   = Carbon::parse($date . ' 17:00:00');

        $slots = [];

        while ($start < $end) {

            $slotStart = $start->copy();
            $slotEnd   = $start->copy()->addMinutes(20);

            if ($slotEnd <= $end) {
                $slots[] = [
                    'start'   => $slotStart->format('H:i'),
                    'end'     => $slotEnd->format('H:i'),
                    'display' => $slotStart->format('H:i') . ' - ' . $slotEnd->format('H:i'),
                    'status'  => 'available',
                ];
            }

            $start->addMinutes(20);
        }

        return $slots;
    }

    // =========================
    // FIXED SLOT LOGIC (TRUE ROOM ISOLATION + STUDIO BLOCK)
    // =========================
    public function getAvailableSlots(string $date, $package = null, $roomId = null): array
    {
        $allSlots = $this->generateTimeSlots($date);

        /*
        --------------------------------------------------
        BOOKING PADA ROOM YANG DIPILIH
        --------------------------------------------------
        */
        $bookings = Booking::where('booking_date', $date)
            ->when($roomId, function ($q) use ($roomId) {
                $q->where('room_id', $roomId);
            })
            ->whereIn('booking_status', [
                BookingStatus::PENDING,
                BookingStatus::CONFIRMED,
            ])
            ->get();

        /*
        --------------------------------------------------
        STUDIO BLOCK PADA ROOM YANG DIPILIH
        --------------------------------------------------
        */
        $studioBlocks = StudioBlock::whereDate('date', $date)
            ->when($roomId, function ($q) use ($roomId) {
                $q->where('room_id', $roomId);
            })
            ->get();

        return array_map(function ($slot) use ($bookings, $studioBlocks) {

            $time = $slot['start'];

            /*
            --------------------------------------------------
            CEK STUDIO BLOCK
            --------------------------------------------------
            */
            $blocked = $studioBlocks->first(function ($block) use ($time) {

                $blockStart = Carbon::parse($block->start_time)->format('H:i');
                $blockEnd   = Carbon::parse($block->end_time)->format('H:i');

                return $time >= $blockStart && $time < $blockEnd;
            });

            if ($blocked) {
                $slot['status'] = 'blocked';
                $slot['reason'] = $blocked->reason; // ambil alasan dari admin

                return $slot;
            }

            /*
            --------------------------------------------------
            CEK BOOKING
            --------------------------------------------------
            */
            $existing = $bookings->filter(function ($booking) use ($time) {
                return Carbon::parse($booking->start_time)->format('H:i') === $time;
            });

            if ($existing->isEmpty()) {
                $slot['status'] = 'available';
                return $slot;
            }

            $slot['status'] = $existing->first()->booking_status === BookingStatus::CONFIRMED
                ? 'confirmed'
                : 'pending';

            return $slot;

        }, $allSlots);
    }

    // =========================
    // SLOT VALIDATION (ROOM BASED + STUDIO BLOCK)
    // =========================
    public function isSlotAvailable(string $date, string $startTime, $roomId = null): bool
    {
        /*
        --------------------------------------------------
        CEK STUDIO BLOCK
        --------------------------------------------------
        */
        $blocked = StudioBlock::whereDate('date', $date)
            ->when($roomId, function ($q) use ($roomId) {
                $q->where('room_id', $roomId);
            })
            ->get()
            ->contains(function ($block) use ($startTime) {

                $blockStart = Carbon::parse($block->start_time)->format('H:i:s');
                $blockEnd   = Carbon::parse($block->end_time)->format('H:i:s');

                return $startTime >= $blockStart && $startTime < $blockEnd;
            });

        if ($blocked) {
            return false;
        }

        /*
        --------------------------------------------------
        CEK BOOKING
        --------------------------------------------------
        */
        return !Booking::where('booking_date', $date)
            ->where('start_time', $startTime)
            ->when($roomId, function ($q) use ($roomId) {
                $q->where('room_id', $roomId);
            })
            ->whereIn('booking_status', [
                BookingStatus::PENDING,
                BookingStatus::CONFIRMED,
            ])
            ->exists();
    }
}