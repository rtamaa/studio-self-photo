<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Booking;
use App\Models\Package;
use App\Models\StudioBlock;
use Carbon\Carbon;
use Illuminate\Http\Request;

class PackageController extends Controller
{
    /**
     * GET /api/packages
     */
    public function index()
    {
        $packages = Package::query()
            ->latest()
            ->get();

        return response()->json([
            'message' => 'List paket berhasil diambil',
            'data' => $packages,
        ]);
    }

    /**
     * GET /api/packages/{package}
     */
    public function show(Package $package)
    {
        return response()->json([
            'message' => 'Detail paket berhasil diambil',
            'data' => $package,
        ]);
    }

    /**
     * GET /api/packages/{id}/available-slots?date=YYYY-MM-DD
     *
     * Mengambil ketersediaan jadwal berdasarkan:
     * - Paket yang dipilih
     * - Durasi paket
     * - Ruangan paket
     * - Booking yang sudah ada
     * - Jadwal blok studio
     */
    public function availableSlots(Request $request, int $id)
    {
        // 1. Validasi tanggal.
        $validated = $request->validate([
            'date' => [
                'required',
                'date_format:Y-m-d',
                'after_or_equal:today',
            ],
        ]);

        // 2. Ambil paket.
        $package = Package::findOrFail($id);

        $date = $validated['date'];
        $roomId = $package->room_id;
        $duration = (int) $package->duration;

        // 3. Validasi konfigurasi paket.
        if (!$package->is_active) {
            return response()->json([
                'success' => false,
                'message' => 'Paket tidak tersedia.',
                'slots' => [],
            ], 422);
        }

        if (!$roomId || $duration <= 0) {
            return response()->json([
                'success' => false,
                'message' => 'Konfigurasi paket belum lengkap.',
                'slots' => [],
            ], 422);
        }

        // 4. Jam operasional studio.
        $opening = Carbon::parse($date . ' 09:00:00');
        $closing = Carbon::parse($date . ' 17:00:00');

        // 5. Status booking yang menggunakan slot.
        $activeStatuses = [
            'pending',
            'waiting_confirmation',
            'confirmed',
        ];

        // 6. Ambil booking aktif ruangan tersebut.
        $existingBookings = Booking::query()
            ->whereDate('booking_date', $date)
            ->where('room_id', $roomId)
            ->whereIn('booking_status', $activeStatuses)
            ->get(['start_time', 'end_time']);

        // 7. Ambil blok studio.
        $studioBlocks = StudioBlock::query()
            ->whereDate('date', $date)
            ->where(function ($query) use ($roomId) {
                $query->where('room_id', $roomId)
                    ->orWhereNull('room_id');
            })
            ->get(['start_time', 'end_time']);

        // 8. Buat slot berdasarkan interval 20 menit.
        $slots = [];

        for (
            $start = $opening->copy();
            $start->copy()->addMinutes($duration)->lte($closing);
            $start->addMinutes(20)
        ) {
            $end = $start->copy()->addMinutes($duration);

            $startTime = $start->format('H:i:s');
            $endTime = $end->format('H:i:s');

            $booked = false;
            $blocked = false;

            // 9. Periksa bentrok booking.
            foreach ($existingBookings as $booking) {
                if (
                    $booking->start_time < $endTime &&
                    $booking->end_time > $startTime
                ) {
                    $booked = true;
                    break;
                }
            }

            // 10. Periksa bentrok blok studio.
            foreach ($studioBlocks as $block) {
                if (
                    $block->start_time < $endTime &&
                    $block->end_time > $startTime
                ) {
                    $blocked = true;
                    break;
                }
            }

            // 11. Periksa waktu yang sudah berlalu.
            $past = $start->lte(now());

            $available = !$booked && !$blocked && !$past;

            // 12. Tentukan alasan slot tidak tersedia.
            $reason = '';

            if ($past) {
                $reason = 'Waktu sudah berlalu';
            } elseif ($blocked) {
                $reason = 'Studio tidak tersedia';
            } elseif ($booked) {
                $reason = 'Slot sudah dibooking';
            }

            // 13. Susun respons sesuai Flutter.
            $slots[] = [
                'start_time' => $start->format('H:i'),
                'end_time' => $end->format('H:i'),
                'available' => $available,
                'reason' => $reason,
            ];
        }

        return response()->json([
            'success' => true,
            'message' => 'Jadwal berhasil diambil.',
            'slots' => $slots,
        ]);
    }
}
