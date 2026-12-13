<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use App\Models\Room;

class Package extends Model
{
    protected $fillable = [
        'name',
        'slug',
        'description',
        'short_description',
        'duration',
        'price',
        'max_people',

        // NEW DISPLAY FIELDS
        'icon',
        'card_color',
        'is_popular',

        'is_active',
        'sort_order',
    ];

    // =========================
    // RELATION (OPTION 1)
    // 1 PACKAGE = 1 ROOM
    // =========================
    public function room()
    {
        return $this->belongsTo(Room::class);
    }

    public function getFormattedPriceAttribute(): string
    {
        return 'Rp ' . number_format($this->price, 0, ',', '.');
    }

    // =========================
    // 🔥 TAMBAHAN AMAN (FILAMENT SAFE ACCESS)
    // =========================

    /**
     * Safe accessor untuk nama room
     * mencegah error jika room null
     */
    public function getRoomNameAttribute(): string
    {
        return $this->room?->name ?? '-';
    }

    /**
     * Safe accessor untuk room id (anti null crash di UI)
     */
    public function getRoomIdSafeAttribute()
    {
        return $this->room_id ?? null;
    }

    /**
     * Scope untuk package aktif (opsional tapi aman)
     */
    public function scopeActive($query)
    {
        return $query->where('is_active', true);
    }
}