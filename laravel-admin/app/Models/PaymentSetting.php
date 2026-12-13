<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class PaymentSetting extends Model
{
    protected $fillable = [
        'setting_key',
        'bank_name',
        'account_number',
        'account_holder',
        'whatsapp_number',
        'is_active',
    ];

    protected $attributes = [
        'setting_key' => 'studio',
        'is_active' => false,
    ];

    protected $casts = [
        'is_active' => 'boolean',
    ];
}
