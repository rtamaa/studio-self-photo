<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\Rules\Password;

class AuthController extends Controller
{
    // ==========================================
    // 1. LOGIN PELANGGAN
    // POST /api/login
    // Kompatibel dengan bcrypt Go dan Laravel
    // ==========================================

    public function login(Request $request)
    {
        // Validasi input login
        $validated = $request->validate([
            'email' => ['required', 'email'],
            'password' => ['required', 'string'],
        ]);

        // Normalisasi email
        $email = strtolower(trim($validated['email']));

        // Cari akun pelanggan
        $user = User::where('email', $email)->first();

        if (!$user) {
            return response()->json([
                'success' => false,
                'message' => 'Email atau password salah',
            ], 401);
        }

        // Ambil hash password dari database
        $storedHash = $user->password;

        // Terima hanya hash bcrypt
        $isBcrypt = is_string($storedHash)
            && preg_match('/^\$2[aby]\$\d{2}\$/', $storedHash) === 1;

        // Verifikasi password
        if (
            !$isBcrypt ||
            !password_verify($validated['password'], $storedHash)
        ) {
            return response()->json([
                'success' => false,
                'message' => 'Email atau password salah',
            ], 401);
        }

        // Migrasi hash bcrypt lama dari Go ke Laravel
        // Hanya dilakukan setelah password benar
        if (str_starts_with($storedHash, '$2a$')) {
            $user->password = Hash::make($validated['password']);
            $user->save();
        }

        // Buat token Laravel Sanctum
        $token = $user
            ->createToken('mobile-token')
            ->plainTextToken;

        // Format data pelanggan sesuai Flutter
        $userData = [
            'id' => $user->id,
            'full_name' => $user->name,
            'email' => $user->email,
            'whatsapp' => $user->phone ?? '',
        ];

        return response()->json([
            'success' => true,
            'message' => 'Login berhasil',
            'user' => $userData,
            'session' => [
                'token' => $token,
            ],
        ], 200);
    }

    // ==========================================
    // 2. LOGOUT PELANGGAN
    // POST /api/logout
    // ==========================================

    public function logout(Request $request)
    {
        // Hapus token Sanctum yang sedang digunakan
        $token = $request->user()->currentAccessToken();

        if ($token) {
            $token->delete();
        }

        return response()->json([
            'success' => true,
            'message' => 'Logout berhasil',
        ], 200);
    }

    // ==========================================
    // 3. MENGAMBIL DATA PROFIL
    // GET /api/me
    // ==========================================

    public function me(Request $request)
    {
        $user = $request->user();

        // Pertahankan field asli untuk kompatibilitas
        // sekaligus tambahkan nama field Flutter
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
    // 4. UPDATE PROFIL
    // PUT /api/me
    // ==========================================

    public function updateProfile(Request $request)
    {
        $user = $request->user();

        // Terima nama field Flutter maupun Laravel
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
            'name' => ['required', 'string', 'max:255'],
            'email' => [
                'required',
                'email',
                'unique:users,email,' . $user->id,
            ],
            'phone' => ['required', 'string', 'max:20'],
        ])->validate();

        // Update database menggunakan kolom asli
        $user->update([
            'name' => trim($validated['name']),
            'email' => strtolower(trim($validated['email'])),
            'phone' => trim($validated['phone']),
        ]);

        $userData = [
            'id' => $user->id,
            'full_name' => $user->name,
            'email' => $user->email,
            'whatsapp' => $user->phone ?? '',
        ];

        return response()->json([
            'success' => true,
            'message' => 'Profil berhasil diperbarui',
            'user' => $userData,
        ], 200);
    }

    // ==========================================
    // 5. GANTI PASSWORD
    // PUT /api/me/password
    // ==========================================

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

        // Mendukung hash bcrypt lama dari Go
        $passwordValid = password_verify(
            $validated['current_password'],
            $user->password
        );

        if (!$passwordValid) {
            return response()->json([
                'success' => false,
                'message' => 'Password lama tidak sesuai',
            ], 422);
        }

        // Simpan password baru menggunakan bcrypt Laravel
        $user->update([
            'password' => Hash::make($validated['password']),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Password berhasil diperbarui',
        ], 200);
    }

    // ==========================================
    // 6. REGISTRASI PELANGGAN
    // POST /api/register
    // Kompatibel dengan Flutter
    // ==========================================

    public function register(Request $request)
    {
        // Terima format Flutter:
        // full_name, email, whatsapp, password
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

        // Simpan ke kolom database Laravel:
        // name, email, phone, password
        $user = User::create([
            'name' => trim($validated['full_name']),
            'email' => strtolower(trim($validated['email'])),
            'phone' => trim($validated['whatsapp']),
            'password' => Hash::make($validated['password']),
        ]);

        // Buat token Sanctum
        $token = $user
            ->createToken('mobile-token')
            ->plainTextToken;

        // Format data untuk Flutter
        $userData = [
            'id' => $user->id,
            'full_name' => $user->name,
            'email' => $user->email,
            'whatsapp' => $user->phone ?? '',
        ];

        return response()->json([
            'success' => true,
            'message' => 'Registrasi berhasil',
            'user_id' => $user->id,
            'user' => $userData,
            'session' => [
                'token' => $token,
            ],
        ], 201);
    }
}
