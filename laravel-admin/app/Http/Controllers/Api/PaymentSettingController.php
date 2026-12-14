<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\PaymentSetting;
use Illuminate\Http\JsonResponse;

class PaymentSettingController extends Controller
{
    // GET /api/payment-settings
    public function index(): JsonResponse
    {
        // Ambil pengaturan pembayaran studio yang aktif.
        $setting = PaymentSetting::query()
            ->where('setting_key', 'studio')
            ->where('is_active', true)
            ->first();

        if (!$setting) {
            return response()->json([
                'success' => true,
                'configured' => false,
                'message' => 'Informasi pembayaran belum dikonfigurasi atau belum aktif.',
                'payment_settings' => null,
            ], 200);
        }

        $settings = [
            'bank_name' => trim((string) $setting->bank_name),
            'account_number' => trim((string) $setting->account_number),
            'account_holder' => trim((string) $setting->account_holder),
            'whatsapp_number' => trim((string) $setting->whatsapp_number),
        ];

        $configured = !in_array('', $settings, true);

        return response()->json([
            'success' => true,
            'configured' => $configured,
            'message' => $configured
                ? 'Informasi pembayaran berhasil diambil.'
                : 'Informasi pembayaran belum lengkap.',
            'payment_settings' => $configured ? $settings : null,
        ], 200);
    }
}
