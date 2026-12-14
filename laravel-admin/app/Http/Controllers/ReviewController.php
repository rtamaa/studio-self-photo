
<?php

namespace App\Http\Controllers\Api;

use App\Enums\BookingStatus;
use App\Http\Controllers\Controller;
use App\Models\Booking;
use App\Models\Review;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class ReviewController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $reviews = Review::with('booking')
            ->where('user_id', $request->user()->id)
            ->latest()
            ->get();

        return response()->json([
            'success' => true,
            'data' => $reviews,
        ]);
    }

    public function show(Request $request, Review $review): JsonResponse
    {
        if ((int) $review->user_id !== (int) $request->user()->id) {
            return response()->json([
                'success' => false,
                'message' => 'Anda tidak memiliki akses ke review ini.',
            ], 403);
        }

        return response()->json([
            'success' => true,
            'data' => $review->load('booking'),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'booking_id' => ['required', 'integer', 'exists:bookings,id'],
            'rating' => ['required', 'integer', 'min:1', 'max:5'],
            'comment' => ['required', 'string', 'min:10', 'max:1000'],
        ]);

        $result = DB::transaction(function () use ($request, $validated) {
            $booking = Booking::query()
                ->whereKey($validated['booking_id'])
                ->lockForUpdate()
                ->firstOrFail();

            if ((int) $booking->user_id !== (int) $request->user()->id) {
                return [
                    'status' => 403,
                    'message' => 'Booking bukan milik Anda.',
                ];
            }

            if ($booking->booking_status !== BookingStatus::CONFIRMED) {
                return [
                    'status' => 422,
                    'message' => 'Review hanya tersedia untuk booking yang dikonfirmasi.',
                ];
            }

            $sessionEnd = Carbon::parse(
                $booking->booking_date->format('Y-m-d')
                . ' '
                . $booking->end_time,
                'Asia/Jakarta'
            );

            if ($sessionEnd->isFuture()) {
                return [
                    'status' => 422,
                    'message' => 'Review dapat dikirim setelah sesi foto selesai.',
                ];
            }

            if (Review::where('booking_id', $booking->id)->exists()) {
                return [
                    'status' => 422,
                    'message' => 'Booking ini sudah memiliki review.',
                ];
            }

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
            'message' => 'Review berhasil dikirim dan menunggu moderasi admin.',
            'data' => $result['review'],
        ], 201);
    }
}
