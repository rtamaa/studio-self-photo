<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;

class JwtAuthController extends Controller
{
    // ==========================================
    // 1. LOGIN JWT
    // POST /api/jwt/login
    // ==========================================

    public function login(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'email' => ['required', 'email'],
            'password' => ['required', 'string'],
        ]);

        $email = strtolower(trim($validated['email']));

        $user = User::query()
            ->where('email', $email)
            ->first();

        if (!$user) {
            return $this->invalidCredentials();
        }

        $storedHash = $user->password;

        // Pertahankan kompatibilitas hash bcrypt lama.
        $isBcrypt = is_string($storedHash)
            && preg_match(
                '/^\$2[aby]\$\d{2}\$/',
                $storedHash
            ) === 1;

        if (
            !$isBcrypt ||
            !password_verify(
                $validated['password'],
                $storedHash
            )
        ) {
            return $this->invalidCredentials();
        }

        // Migrasikan hash bcrypt lama bila diperlukan.
        if (str_starts_with($storedHash, '$2a$')) {
            $user->password = Hash::make(
                $validated['password']
            );

            $user->save();
        }

        // Buat JWT menggunakan guard api.
        $token = auth('api')->login($user);

        return response()->json([
            'success' => true,
            'message' => 'Login JWT berhasil',
            'user' => $this->formatUser($user),
            'session' => [
                'token' => $token,
                'token_type' => 'Bearer',
                'expires_in' => auth('api')
                    ->factory()
                    ->getTTL() * 60,
            ],
        ], 200);
    }

    // ==========================================
    // 2. PROFIL PELANGGAN JWT
    // GET /api/jwt/me
    // ==========================================

    public function me(Request $request): JsonResponse
    {
        $user = $request->user();

        return response()->json([
            'id' => $user->id,
            'name' => $user->name,
            'full_name' => $user->name,
            'email' => $user->email,
            'phone' => $user->phone,
            'whatsapp' => $user->phone ?? '',
        ], 200);
    }

    // ==========================================
    // 3. LOGOUT JWT
    // POST /api/jwt/logout
    // ==========================================

    public function logout(): JsonResponse
    {
        // Invalidasi JWT menggunakan blacklist package.
        auth('api')->logout();

        return response()->json([
            'success' => true,
            'message' => 'Logout JWT berhasil',
        ], 200);
    }

    // ==========================================
    // HELPER
    // ==========================================

    private function invalidCredentials(): JsonResponse
    {
        return response()->json([
            'success' => false,
            'message' => 'Email atau password salah',
        ], 401);
    }

    private function formatUser(User $user): array
    {
        return [
            'id' => $user->id,
            'full_name' => $user->name,
            'email' => $user->email,
            'whatsapp' => $user->phone ?? '',
        ];
    }
}
