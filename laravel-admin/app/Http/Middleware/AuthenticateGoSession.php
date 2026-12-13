<?php

namespace App\Http\Middleware;

use App\Models\User;
use Closure;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;
use Symfony\Component\HttpFoundation\Response;

class AuthenticateGoSession
{
    public function handle(
        Request $request,
        Closure $next
    ): Response {
        // Ambil token Bearer dari Flutter.
        $token = $request->bearerToken();

        if (! is_string($token) || $token === '') {
            return response()->json([
                'message' => 'Silakan login terlebih dahulu.',
            ], 401);
        }

        // Go menyimpan SHA-256 token, bukan token asli.
        $tokenHash = hash('sha256', $token);

        // Periksa token belum dicabut dan belum kedaluwarsa.
        $session = DB::table('user_sessions')
            ->where('token_hash', $tokenHash)
            ->whereNull('revoked_at')
            ->where('expires_at', '>', gmdate('Y-m-d H:i:s'))
            ->first();

        if (! $session) {
            return response()->json([
                'message' => 'Sesi login tidak valid atau sudah berakhir.',
            ], 401);
        }

        // Ambil akun dari tabel users yang digunakan bersama.
        $user = User::query()->find($session->user_id);

        if (! $user) {
            return response()->json([
                'message' => 'Akun pelanggan tidak ditemukan.',
            ], 401);
        }

        // Kenalkan user kepada Request dan Laravel Auth.
        $request->setUserResolver(
            fn (?string $guard = null) => $user
        );

        Auth::guard('web')->setUser($user);
        Auth::shouldUse('web');

        return $next($request);
    }
}
