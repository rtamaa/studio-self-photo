<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\Rules\Password;

class AuthController extends Controller
{
    /*
    |--------------------------------------------------------------------------
    | 1. LOGIN PELANGGAN - LEGACY SANCTUM
    |--------------------------------------------------------------------------
    |
    | POST /api/login
    |
    | Dipertahankan sementara selama migrasi.
    | Flutter baru menggunakan /api/jwt/login
    | melalui JwtAuthController.
    |
    */

    public function login(Request $request)
    {
        $validated = $request->validate([
            'email' => ['required', 'email'],
            'password' => ['required', 'string'],
        ]);

        // Normalisasi email.
        $email = strtolower(trim($validated['email']));

        $user = User::where('email', $email)->first();

        if (!$user) {
            return response()->json([
                'success' => false,
                'message' => 'Email atau password salah',
            ], 401);
        }

        // Kompatibilitas bcrypt lama dari Go.
        $storedHash = $user->password;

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
            return response()->json([
                'success' => false,
                'message' => 'Email atau password salah',
            ], 401);
        }

        // Migrasi bcrypt Go ke hash Laravel
        // hanya setelah password berhasil diverifikasi.
        if (str_starts_with($storedHash, '$2a$')) {
            $user->password = Hash::make(
                $validated['password']
            );

            $user->save();
        }

        // Token Sanctum hanya untuk endpoint lama.
        $token = $user
            ->createToken('mobile-token')
            ->plainTextToken;

        return response()->json([
            'success' => true,
            'message' => 'Login berhasil',
            'user' => $this->formatUser($user),
            'session' => [
                'token' => $token,
            ],
        ], 200);
    }

    /*
    |--------------------------------------------------------------------------
    | 2. LOGOUT - LEGACY SANCTUM
    |--------------------------------------------------------------------------
    |
    | POST /api/logout
    |
    | Logout JWT ditangani JwtAuthController.
    |
    */

    public function logout(Request $request)
    {
        $user = $request->user();

        $token = $user?->currentAccessToken();

        if ($token) {
            $token->delete();
        }

        return response()->json([
            'success' => true,
            'message' => 'Logout berhasil',
        ], 200);
    }

    /*
    |--------------------------------------------------------------------------
    | 3. PROFIL PELANGGAN
    |--------------------------------------------------------------------------
    |
    | GET /api/me       -> Sanctum
    | GET /api/jwt/me   -> JwtAuthController
    |
    | Fungsi ini dipertahankan untuk API lama.
    |
    */

    public function me(Request $request)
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

    /*
    |--------------------------------------------------------------------------
    | 4. UPDATE PROFIL PELANGGAN
    |--------------------------------------------------------------------------
    |
    | PUT /api/me       -> Sanctum
    | PUT /api/jwt/me   -> JWT
    |
    | Mendukung kedua middleware autentikasi.
    |
    */

    public function updateProfile(Request $request)
    {
        $user = $request->user();

        // Menerima field dari Flutter
        // maupun nama kolom Laravel.
        $name = $request->input(
            'full_name',
            $request->input('name')
        );

        $phone = $request->input(
            'whatsapp',
            $request->input('phone')
        );

        $validated = validator([
            'name' => $name,
            'email' => $request->input('email'),
            'phone' => $phone,
        ], [
            'name' => [
                'required',
                'string',
                'max:255',
            ],
            'email' => [
                'required',
                'email',
                'unique:users,email,' . $user->id,
            ],
            'phone' => [
                'required',
                'string',
                'max:20',
            ],
        ])->validate();

        // Simpan ke kolom database asli.
        $user->update([
            'name' => trim($validated['name']),
            'email' => strtolower(
                trim($validated['email'])
            ),
            'phone' => trim($validated['phone']),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Profil berhasil diperbarui',
            'user' => $this->formatUser($user),
        ], 200);
    }

    /*
    |--------------------------------------------------------------------------
    | 5. GANTI PASSWORD
    |--------------------------------------------------------------------------
    |
    | PUT /api/me/password       -> Sanctum
    | PUT /api/jwt/me/password   -> JWT
    |
    | Mempertahankan validasi password lama.
    |
    */

    public function updatePassword(Request $request)
    {
        $user = $request->user();

        $validated = $request->validate([
            'current_password' => [
                'required',
                'string',
            ],
            'password' => [
                'required',
                'string',
                'confirmed',
                Password::defaults(),
            ],
        ]);

        // Verifikasi bcrypt Go maupun Laravel.
        $storedHash = $user->password;

        $passwordValid = is_string($storedHash)
            && password_verify(
                $validated['current_password'],
                $storedHash
            );

        if (!$passwordValid) {
            return response()->json([
                'success' => false,
                'message' => 'Password lama tidak sesuai',
            ], 422);
        }

        // Simpan password baru.
        $user->update([
            'password' => Hash::make(
                $validated['password']
            ),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Password berhasil diperbarui',
        ], 200);
    }

    /*
    |--------------------------------------------------------------------------
    | 6. REGISTRASI PELANGGAN - TANPA TOKEN SANCTUM
    |--------------------------------------------------------------------------
    |
    | POST /api/register
    |
    | Registrasi hanya membuat akun pelanggan.
    | Tidak membuat token Sanctum ataupun JWT.
    |
    | Setelah registrasi, Flutter mengarahkan
    | pelanggan ke halaman Login JWT.
    |
    */

    public function register(Request $request)
    {
        // Format request dari Flutter.
        $validated = $request->validate([
            'full_name' => [
                'required',
                'string',
                'max:255',
            ],
            'email' => [
                'required',
                'email',
                'unique:users,email',
            ],
            'whatsapp' => [
                'required',
                'string',
                'max:20',
            ],
            'password' => [
                'required',
                'string',
                'min:6',
            ],
        ]);

        // Simpan akun ke database MariaDB.
        $user = User::create([
            'name' => trim(
                $validated['full_name']
            ),
            'email' => strtolower(
                trim($validated['email'])
            ),
            'phone' => trim(
                $validated['whatsapp']
            ),
            'password' => Hash::make(
                $validated['password']
            ),
        ]);

        // Tidak memanggil createToken().
        // JWT baru diberikan saat pelanggan login.

        return response()->json([
            'success' => true,
            'message' => 'Registrasi berhasil',
            'user_id' => $user->id,
            'user' => $this->formatUser($user),
        ], 201);
    }

    /*
    |--------------------------------------------------------------------------
    | 7. HELPER FORMAT DATA PELANGGAN
    |--------------------------------------------------------------------------
    |
    | Menjaga respons konsisten dengan Flutter.
    |
    */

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
