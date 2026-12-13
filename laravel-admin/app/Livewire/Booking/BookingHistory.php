<?php

namespace App\Livewire\Booking;

use Livewire\Component;
use App\Models\Booking;
use App\Services\BookingService;

class BookingHistory extends Component
{
    public string $statusFilter = 'all';

    /**
     * Cancel booking
     */
    public function cancelBooking($bookingId)
    {
        $booking = Booking::where('id', $bookingId)
            ->where('user_id', auth()->id())
            ->first();

        if ($booking) {
            app(BookingService::class)->cancelBooking(
                $booking,
                'Dibatalkan oleh pelanggan'
            );
        }
    }

    /**
     * Reactive booking data (AUTO UPDATE WHEN FILTER CHANGES)
     */
    public function getBookingsProperty()
    {
        $query = Booking::with('package')
            ->where('user_id', auth()->id())
            ->orderBy('created_at', 'desc');

        // 🔵 FILTER: CONFIRMED
        if ($this->statusFilter === 'confirmed') {
            $query->where('booking_status', 'confirmed');
        }

        // 🟡 FILTER: MENUNGGU (pending + waiting_confirmation)
        if ($this->statusFilter === 'pending') {
            $query->whereIn('booking_status', [
                'pending',
                'waiting_confirmation'
            ]);
        }

        // 🔴 FILTER: CANCELLED (DIBATALKAN)
        if ($this->statusFilter === 'cancelled') {
            $query->where('booking_status', 'cancelled');
        }

        // ALL → no filter

        return $query->get();
    }

    public function render()
    {
        return view('livewire.booking.booking-history')
            ->layout('components.layouts.livewire');
    }
}