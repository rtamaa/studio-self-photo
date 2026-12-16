<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Facades\Storage;
use App\Models\Room;

class Package extends Model
{
    protected $fillable = [
        'name',
        'slug',
        'description',
        'short_description',

        // Foto paket yang diunggah admin
        'image',

        'duration',
        'price',
        'max_people',

        // Display fields
        'icon',
        'card_color',
        'is_popular',

        'is_active',
        'sort_order',
    ];

    // Tambahkan image_url pada respons JSON
    protected $appends = [
        'image_url',
    ];

    // =========================
    // URL FOTO PAKET
    // =========================
    public function getImageUrlAttribute(): ?string
    {
        if (empty($this->image)) {
            return null;
        }

        return url(Storage::disk('public')->url($this->image));
    }

    // =========================
    // RELATION: 1 PACKAGE = 1 ROOM
    // =========================
    public function room()
    {
        return $this->belongsTo(Room::class);
    }

    // =========================
    // FORMAT HARGA
    // =========================
    public function getFormattedPriceAttribute(): string
    {
        return 'Rp ' . number_format($this->price, 0, ',', '.');
    }

    // =========================
    // SAFE ACCESSORS
    // =========================

    /**
     * Mengambil nama room dengan aman,
     * termasuk ketika room belum tersedia.
     */
    public function getRoomNameAttribute(): string
    {
        return $this->room?->name ?? '-';
    }

    /**
     * Mengambil room ID tanpa error
     * ketika nilainya null.
     */
    public function getRoomIdSafeAttribute()
    {
        return $this->room_id ?? null;
    }

    /**
     * Scope untuk mengambil paket aktif.
     */
    public function scopeActive($query)
    {
        return $query->where('is_active', true);
    }
}
