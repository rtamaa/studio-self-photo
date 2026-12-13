<?php

namespace App\Services;

use App\Enums\BookingStatus;
use App\Enums\PaymentStatus;
use App\Models\Booking;
use App\Models\BookingLog;
use App\Models\Payment;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;

class PaymentVerificationService
{
    /**
     * Status flow: pending -> waiting_confirmation -> confirmed / cancelled.
     * Bukti pembayaran tetap diperiksa melalui WhatsApp, bukan diupload ke aplikasi.
     */
    public function process(Payment $payment, string $action, int $adminId): array
    {
        if (! in_array($action, ['start', 'approve', 'reject'], true)) {
            return ['success' => false, 'message' => 'Aksi verifikasi tidak dikenali.'];
        }

        try {
            return DB::transaction(function () use ($payment, $action, $adminId): array {
                // Lock data agar dua admin tidak memproses pembayaran bersamaan.
                $lockedPayment = Payment::query()
                    ->whereKey($payment->getKey())
                    ->lockForUpdate()
                    ->first();

                if (! $lockedPayment) {
                    return ['success' => false, 'message' => 'Pembayaran tidak ditemukan.'];
                }

                $booking = Booking::query()
                    ->whereKey($lockedPayment->booking_id)
                    ->lockForUpdate()
                    ->first();

                if (! $booking) {
                    return ['success' => false, 'message' => 'Booking terkait tidak ditemukan.'];
                }

                if ($lockedPayment->status !== PaymentStatus::PENDING) {
                    return ['success' => false, 'message' => 'Pembayaran sudah diproses.'];
                }

                $before = $booking->booking_status?->value;

                if ($action === 'start') {
                    if ($booking->booking_status !== BookingStatus::PENDING) {
                        return ['success' => false, 'message' => 'Hanya booking menunggu pembayaran yang dapat mulai diverifikasi.'];
                    }

                    $booking->booking_status = BookingStatus::WAITING_CONFIRMATION;
                    $booking->save();
                    $logAction = 'payment_verification_started';
                    $description = 'Admin menerima bukti transfer via WhatsApp dan mulai verifikasi manual.';
                    $message = 'Booking sekarang menunggu konfirmasi admin.';
                } elseif ($action === 'approve') {
                    if ($booking->booking_status !== BookingStatus::WAITING_CONFIRMATION) {
                        return ['success' => false, 'message' => 'Mulai verifikasi pembayaran sebelum menyetujui.'];
                    }

                    $lockedPayment->status = PaymentStatus::SUCCESS;
                    $lockedPayment->paid_at = now();
                    $lockedPayment->save();

                    $booking->booking_status = BookingStatus::CONFIRMED;
                    $booking->paid_at = now();
                    $booking->save();
                    $logAction = 'payment_approved';
                    $description = 'Admin memverifikasi transfer melalui WhatsApp dan menyetujui pembayaran.';
                    $message = 'Pembayaran berhasil diverifikasi dan booking dikonfirmasi.';
                } else {
                    if ($booking->booking_status !== BookingStatus::WAITING_CONFIRMATION) {
                        return ['success' => false, 'message' => 'Mulai verifikasi pembayaran sebelum menolak.'];
                    }

                    $lockedPayment->status = PaymentStatus::FAILED;
                    $lockedPayment->save();

                    $booking->booking_status = BookingStatus::CANCELLED;
                    $booking->cancellation_reason = 'Pembayaran tidak valid berdasarkan verifikasi admin';
                    $booking->save();
                    $logAction = 'payment_rejected';
                    $description = 'Admin menolak bukti pembayaran setelah verifikasi manual melalui WhatsApp.';
                    $message = 'Pembayaran ditolak dan booking dibatalkan.';
                }

                BookingLog::create([
                    'booking_id' => $booking->id,
                    'created_by' => $adminId,
                    'action' => $logAction,
                    'description' => $description . ' (' . $before . ' -> ' . $booking->booking_status->value . ')',
                ]);

                return ['success' => true, 'message' => $message];
            }, 3);
        } catch (\Throwable $e) {
            Log::error('Gagal memverifikasi pembayaran manual', [
                'payment_id' => $payment->getKey(),
                'action' => $action,
                'error' => $e->getMessage(),
            ]);
            return ['success' => false, 'message' => 'Verifikasi gagal. Periksa log server sebelum mencoba lagi.'];
        }
    }
}
