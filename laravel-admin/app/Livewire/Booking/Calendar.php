<?php

namespace App\Livewire\Booking;

use Livewire\Component;
use App\Services\SlotService;
use App\Models\Package;
use App\Models\Booking;
use Carbon\Carbon;

class Calendar extends Component
{
    public $selectedDate;
    public $availableSlots = [];
    public $packages;
    public $selectedPackage = null;
    public $selectedSlot = null;
    public $showBookingForm = false;

    public $currentMonth;
    public $currentYear;
    public $calendarDays = [];

    public function mount()
    {
        $this->selectedDate = Carbon::now()->addDay()->format('Y-m-d');

        $this->currentMonth = Carbon::now()->month;
        $this->currentYear  = Carbon::now()->year;

        $this->packages = Package::where('is_active', true)->get();

        // 🔥 penting: auto select biar tidak null
        $this->selectedPackage = $this->packages->first()?->id;

        $this->generateCalendar();
        $this->loadData();
    }

    // =========================
    // AUTO REFRESH PACKAGE
    // =========================
    public function updatedSelectedPackage()
    {
        $this->selectedSlot = null;
        $this->loadData();
    }

    public function updatedCurrentMonth()
    {
        $this->generateCalendar();
    }

    public function updatedCurrentYear()
    {
        $this->generateCalendar();
    }

    // =========================
    // LOAD SLOT DATA
    // =========================
    public function loadData()
    {
        $slotService = app(SlotService::class);

        $package = $this->selectedPackage
            ? Package::find($this->selectedPackage)
            : null;

        /*
        --------------------------------------------------
        🔥 AMBIL ROOM DARI PACKAGE
        --------------------------------------------------
        */
        $roomId = $package?->room_id;

        $slots = $slotService->getAvailableSlots(
            $this->selectedDate,
            $package,
            $roomId
        );

        $this->availableSlots = collect($slots)->map(function ($slot) {
            return [
                'start'   => $slot['start'],
                'end'     => $slot['end'],
                'display' => $slot['display'],
                'status'  => $slot['status'] ?? 'available',
                'reason'  => $slot['reason'] ?? null,
            ];
        })->toArray();
    }

    // =========================
    // CALENDAR GENERATOR
    // =========================
    public function generateCalendar()
    {
        $startOfMonth = Carbon::create($this->currentYear, $this->currentMonth, 1);

        $startDate = $startOfMonth->copy()->startOfWeek(Carbon::MONDAY);
        $endDate   = $startOfMonth->copy()->endOfMonth()->endOfWeek(Carbon::SUNDAY);

        $this->calendarDays = [];

        for ($date = $startDate->copy(); $date->lte($endDate); $date->addDay()) {

            $this->calendarDays[] = [
                'date' => $date->format('Y-m-d'),
                'day'  => $date->day,
                'month'=> $date->month,
                'isCurrentMonth' => $date->month === $this->currentMonth,

                'hasBooking' => Booking::whereDate('booking_date', $date)
                    ->whereIn('booking_status', ['pending', 'confirmed'])
                    ->exists(),
            ];
        }
    }

    // =========================
    // ACTIONS
    // =========================
    public function selectDate($date)
    {
        $this->selectedDate = $date;
        $this->selectedSlot = null;
        $this->showBookingForm = false;

        $this->loadData();
    }

    public function selectSlot($slot)
    {
        $this->selectedSlot = $slot;
        $this->showBookingForm = true;
    }

    public function refreshSlots()
    {
        $this->loadData();
        $this->generateCalendar();
    }

    public function render()
    {
        return view('livewire.booking.calendar', [
            'packages'        => $this->packages,
            'selectedDate'    => $this->selectedDate,
            'availableSlots'  => $this->availableSlots,
            'selectedPackage' => $this->selectedPackage,
            'selectedSlot'    => $this->selectedSlot,
            'showBookingForm' => $this->showBookingForm,
            'calendarDays'    => $this->calendarDays,
            'currentMonth'    => $this->currentMonth,
            'currentYear'     => $this->currentYear,
        ])->layout('components.layouts.livewire');
    }
}