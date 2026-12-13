<?php

namespace App\Models;

use App\Enums\BookingStatus;
use Illuminate\Database\Eloquent\Model;
use App\Models\Payment;
use App\Models\BookingLog;
use App\Models\Review;
use Carbon\Carbon;

class Booking extends Model
{
    protected $fillable = [
        'user_id',
        'package_id',
        'booking_date',
        'start_time',
        'end_time',
        'special_request',
        'booking_status',
        'paid_at',
        'cancellation_reason',
        'room_id',
    ];

    protected $casts = [
        'booking_date'   => 'date',
        'booking_status' => BookingStatus::class,
        'paid_at'        => 'datetime',
    ];

    // =========================
    // RELATIONS
    // =========================

    public function user()
    {
        return $this->belongsTo(User::class);
    }

    public function package()
    {
        return $this->belongsTo(Package::class);
    }

    public function payment()
    {
        return $this->hasOne(Payment::class);
    }

    public function logs()
    {
        return $this->hasMany(BookingLog::class);
    }

    public function review()
    {
        return $this->hasOne(Review::class);
    }

    // =========================
    // ROOM ACCESS (CLEAN FIX)
    // =========================

    public function getRoomAttribute()
    {
        return $this->package?->room;
    }

    public function getRoomNameAttribute()
    {
        return $this->package?->room?->name ?? '-';
    }

    /**
     * FIX: jangan expose room_id dari package sebagai accessor
     * supaya tidak bentrok dengan DB column room_id
     */
    public function getPackageRoomIdAttribute()
    {
        return $this->package?->room_id;
    }

    // =========================
    // 💣 CORE RULE: BOOKING CONFLICT CHECK
    // =========================

    public static function isConflict($packageId, $roomId, $date, $time): bool
    {
        return self::where('booking_date', $date)
            ->where('start_time', $time)
            ->where('package_id', $packageId)
            ->where('room_id', $roomId)
            ->exists();
    }

    // =========================
    // PAYMENT HELPERS
    // =========================

    public function hasPayment(): bool
    {
        return $this->payment()->exists();
    }

    public function isPaid(): bool
    {
        return $this->payment?->status === \App\Enums\PaymentStatus::SUCCESS;
    }

    // =========================
    // STATUS HELPERS
    // =========================

    public function isPending(): bool
    {
        return $this->booking_status === BookingStatus::PENDING;
    }

    public function isConfirmed(): bool
    {
        return $this->booking_status === BookingStatus::CONFIRMED;
    }

    public function isCancelled(): bool
    {
        return $this->booking_status === BookingStatus::CANCELLED;
    }

    // =========================
    // CANCEL RULE
    // =========================

    public function canBeCancelledBy($user): bool
    {
        if (!$user) return false;

        if ($user->hasRole('admin')) {
            return !$this->isCancelled();
        }

        if ($user->id === $this->user_id) {

            if ($this->isCancelled()) return false;

            $bookingDate = Carbon::parse($this->booking_date);

            return now()->lt($bookingDate->copy()->subDay());
        }

        return false;
    }

    // =========================
    // RESCHEDULE RULE
    // =========================

    public function canBeRescheduledBy($user): bool
    {
        return $user?->hasRole('admin')
            && in_array($this->booking_status, [
                BookingStatus::PENDING,
                BookingStatus::CONFIRMED,
            ]);
    }

    // =========================
    // SAFE HELPER
    // =========================

    public function getPackageSafeAttribute()
    {
        return $this->package()->with('room')->first();
    }

    // =========================
    // AUTO ENFORCE ROOM
    // =========================

    protected static function booted()
    {
        static::saving(function ($booking) {

            if ($booking->package_id && !$booking->room_id) {
                $booking->room_id = $booking->package?->room_id;
            }
        });
    }
}