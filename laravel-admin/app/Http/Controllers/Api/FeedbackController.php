<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Feedback;
use Illuminate\Http\Request;

class FeedbackController extends Controller
{
    /**
     * Menampilkan semua feedback milik user yang login.
     */
    public function index(Request $request)
    {
        $feedbacks = Feedback::where('user_id', $request->user()->id)
            ->latest()
            ->get();

        return response()->json([
            'success' => true,
            'message' => 'Daftar feedback berhasil diambil.',
            'data' => $feedbacks,
        ]);
    }

    /**
     * Menampilkan detail feedback.
     */
    public function show(Request $request, Feedback $feedback)
    {
        if ($feedback->user_id !== $request->user()->id) {
            return response()->json([
                'success' => false,
                'message' => 'Anda tidak memiliki akses ke feedback ini.',
            ], 403);
        }

        return response()->json([
            'success' => true,
            'data' => $feedback,
        ]);
    }

    /**
     * Mengirim feedback baru.
     */
    public function store(Request $request)
    {
        $validated = $request->validate([
            'message'  => 'required|string|max:1000',
            'priority' => 'nullable|in:low,medium,high',
        ]);

        $feedback = Feedback::create([
            'user_id'     => $request->user()->id,
            'name'        => $request->user()->name,
            'message'     => $validated['message'],
            'priority'    => $validated['priority'] ?? 'low',
            'status'      => 'new',
            'admin_reply' => null,
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Feedback berhasil dikirim.',
            'data' => $feedback,
        ], 201);
    }
}