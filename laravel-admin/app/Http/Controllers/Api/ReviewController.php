<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Booking;
use App\Models\Review;
use Illuminate\Http\Request;

class ReviewController extends Controller
{
    /**
     * List review milik user yang login
     */
    public function index(Request $request)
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

    /**
     * Detail review
     */
    public function show(Review $review)
    {
        return response()->json([
            'success' => true,
            'data' => $review->load('booking'),
        ]);
    }

    /**
     * Kirim review
     */
    public function store(Request $request)
    {
        $validated = $request->validate([
            'booking_id' => 'required|exists:bookings,id',
            'rating' => 'required|integer|min:1|max:5',
            'comment' => 'required|string|max:1000',
        ]);

        $booking = Booking::findOrFail($validated['booking_id']);

        if ($booking->user_id != $request->user()->id) {
            return response()->json([
                'success' => false,
                'message' => 'Booking bukan milik Anda.'
            ], 403);
        }

        if (Review::where('booking_id', $booking->id)->exists()) {
            return response()->json([
                'success' => false,
                'message' => 'Booking ini sudah memiliki review.'
            ], 422);
        }

        $review = Review::create([
            'user_id'      => $request->user()->id,
            'booking_id'   => $booking->id,
            'name'         => $request->user()->name,
            'rating'       => $validated['rating'],
            'comment'      => $validated['comment'],
            'status'       => 'pending',
            'is_verified'  => false,
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Review berhasil dikirim.',
            'data' => $review,
        ], 201);
    }
}