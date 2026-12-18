<?php

namespace App\Http\Controllers\Api;

use App\Enums\BookingStatus;
use App\Http\Controllers\Controller;
use App\Models\Booking;
use App\Models\Review;
use Carbon\Carbon;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class ReviewController extends Controller
{
    // ==========================================
    // 1. DAFTAR REVIEW PELANGGAN
    // GET /api/jwt/reviews
    // ==========================================

    public function index(Request $request)
    {
        $reviews = Review::with('booking')
            ->where('user_id', $request->user()->id)
            ->latest()
            ->get();

        return response()->json([
            'success' => true,
            'data' => $reviews,
        ], 200);
    }

    // ==========================================
    // 2. DETAIL REVIEW PELANGGAN
    // GET /api/jwt/reviews/{review}
    // ==========================================

    public function show(Request $request, Review $review)
    {
        // Pelanggan hanya boleh melihat review sendiri.
        if (
            (int) $review->user_id !==
            (int) $request->user()->id
        ) {
            return response()->json([
                'success' => false,
                'message' => 'Kamu tidak memiliki akses ke review ini.',
            ], 403);
        }

        return response()->json([
            'success' => true,
            'data' => $review->load('booking'),
        ], 200);
    }

    // ==========================================
    // 3. KIRIM REVIEW PELANGGAN
    // POST /api/jwt/reviews
    // ==========================================

    public function store(Request $request)
    {
        $validated = $request->validate([
            'booking_id' => [
                'required',
                'integer',
                'exists:bookings,id',
            ],
            'rating' => [
                'required',
                'integer',
                'min:1',
                'max:5',
            ],
            'comment' => [
                'required',
                'string',
                'max:1000',
            ],
        ]);

        $result = DB::transaction(function () use (
            $request,
            $validated
        ) {
            // Kunci baris booking agar dua review
            // untuk booking yang sama tidak diproses bersamaan.
            $booking = Booking::query()
                ->whereKey($validated['booking_id'])
                ->lockForUpdate()
                ->firstOrFail();

            // Pastikan booking milik pelanggan.
            if (
                (int) $booking->user_id !==
                (int) $request->user()->id
            ) {
                return [
                    'status' => 403,
                    'message' => 'Booking bukan milik Anda.',
                ];
            }

            // Hanya booking dikonfirmasi
            // yang boleh memberikan review.
            if (
                $booking->booking_status !==
                BookingStatus::CONFIRMED
            ) {
                return [
                    'status' => 422,
                    'message' =>
                        'Hanya booking dikonfirmasi yang dapat direview.',
                ];
            }

            // Pastikan sesi foto sudah selesai.
            $bookingDate = $booking->booking_date->format('Y-m-d');

            $endTime = substr(
                (string) $booking->getRawOriginal('end_time'),
                0,
                8
            );

            $sessionEnd = Carbon::createFromFormat(
                'Y-m-d H:i:s',
                $bookingDate . ' ' . $endTime,
                config('app.timezone')
            );

            if (now()->lt($sessionEnd)) {
                return [
                    'status' => 422,
                    'message' =>
                        'Review hanya dapat dikirim setelah sesi foto selesai.',
                ];
            }

            // Satu booking hanya boleh memiliki satu review.
            if (
                Review::where('booking_id', $booking->id)
                    ->exists()
            ) {
                return [
                    'status' => 422,
                    'message' => 'Booking ini sudah memiliki review.',
                ];
            }

            // Simpan review baru.
            $review = Review::create([
                'user_id' => $request->user()->id,
                'booking_id' => $booking->id,
                'name' => $request->user()->name,
                'rating' => $validated['rating'],
                'comment' => $validated['comment'],
                'status' => 'pending',
                'is_verified' => false,
            ]);

            return [
                'status' => 201,
                'message' => 'Review berhasil dikirim.',
                'review' => $review,
            ];
        });

        if ($result['status'] !== 201) {
            return response()->json([
                'success' => false,
                'message' => $result['message'],
            ], $result['status']);
        }

        return response()->json([
            'success' => true,
            'message' => $result['message'],
            'data' => $result['review'],
        ], 201);
    }
}
