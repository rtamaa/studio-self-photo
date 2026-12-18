<?php

use Illuminate\Support\Facades\Route;

use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\BookingController;
use App\Http\Controllers\Api\PackageController;
use App\Http\Controllers\Api\ReviewController;
use App\Http\Controllers\Api\FeedbackController;
use App\Http\Controllers\Api\PaymentSettingController;
use App\Http\Controllers\Api\JwtAuthController;

use App\Http\Middleware\EnsureJwtPasswordUnchanged;

/*
|--------------------------------------------------------------------------
| 1. PUBLIC ROUTES
|--------------------------------------------------------------------------
|
| Endpoint publik yang dapat diakses tanpa login.
| Endpoint Sanctum lama tetap dipertahankan
| selama proses migrasi menuju JWT.
|
*/

// ==========================================
// AUTENTIKASI PELANGGAN
// ==========================================

// Login lama menggunakan Sanctum.
Route::post(
    '/login',
    [AuthController::class, 'login']
);

// Registrasi pelanggan.
// Registrasi tidak lagi membuat token Sanctum.
Route::post(
    '/register',
    [AuthController::class, 'register']
);

// ==========================================
// PAKET FOTO DAN KETERSEDIAAN JADWAL
// ==========================================

Route::get(
    '/packages',
    [PackageController::class, 'index']
);

Route::get(
    '/packages/{id}',
    [PackageController::class, 'show']
);

Route::get(
    '/packages/{id}/available-slots',
    [PackageController::class, 'availableSlots']
);

// ==========================================
// INFORMASI PEMBAYARAN MANUAL
// ==========================================

Route::get(
    '/payment-settings',
    [PaymentSettingController::class, 'index']
);

/*
|--------------------------------------------------------------------------
| 2. PROTECTED ROUTES - LARAVEL SANCTUM
|--------------------------------------------------------------------------
|
| Endpoint lama dipertahankan sementara.
| Tidak menggunakan middleware JWT baru.
|
*/

Route::middleware('auth:sanctum')->group(function () {

    // ======================================
    // AUTENTIKASI DAN PROFIL
    // ======================================

    Route::post(
        '/logout',
        [AuthController::class, 'logout']
    );

    Route::get(
        '/me',
        [AuthController::class, 'me']
    );

    Route::put(
        '/me',
        [AuthController::class, 'updateProfile']
    );

    Route::put(
        '/me/password',
        [AuthController::class, 'updatePassword']
    );

    // ======================================
    // BOOKING PELANGGAN
    // ======================================

    Route::get(
        '/bookings',
        [BookingController::class, 'index']
    );

    Route::get(
        '/bookings/{booking}',
        [BookingController::class, 'show']
    );

    Route::post(
        '/bookings',
        [BookingController::class, 'store']
    );

    Route::patch(
        '/bookings/{booking}/cancel',
        [BookingController::class, 'cancel']
    );

    // ======================================
    // REVIEW PELANGGAN
    // ======================================

    Route::get(
        '/reviews',
        [ReviewController::class, 'index']
    );

    Route::get(
        '/reviews/{review}',
        [ReviewController::class, 'show']
    );

    Route::post(
        '/reviews',
        [ReviewController::class, 'store']
    );

    // ======================================
    // FEEDBACK PELANGGAN
    // ======================================

    Route::get(
        '/feedback',
        [FeedbackController::class, 'index']
    );

    Route::get(
        '/feedback/{feedback}',
        [FeedbackController::class, 'show']
    );

    Route::post(
        '/feedback',
        [FeedbackController::class, 'store']
    );

    // ======================================
    // ADMIN BOOKINGS API
    // ======================================

    // Role admin tetap diperiksa controller.
    Route::get(
        '/admin/bookings',
        [BookingController::class, 'adminIndex']
    );
});

/*
|--------------------------------------------------------------------------
| 3. JWT AUTHENTICATION - FLUTTER
|--------------------------------------------------------------------------
|
| JWT digunakan oleh aplikasi Flutter.
|
| Middleware:
| 1. auth:api
|    Memverifikasi token JWT dan pengguna.
|
| 2. EnsureJwtPasswordUnchanged
|    Memastikan token masih sesuai dengan
|    versi password pengguna saat ini.
|
| Jika password berubah, JWT lama ditolak.
|
*/

Route::prefix('jwt')->group(function () {

    // ======================================
    // LOGIN JWT
    // ======================================

    Route::middleware('throttle:5,1')->post(
        '/login',
        [JwtAuthController::class, 'login']
    );

    // ======================================
    // PROTECTED JWT ROUTES
    // ======================================

    Route::middleware([
        'auth:api',
        EnsureJwtPasswordUnchanged::class,
    ])->group(function () {

        // ==================================
        // PROFIL PELANGGAN
        // ==================================

        Route::get(
            '/me',
            [JwtAuthController::class, 'me']
        );

        Route::put(
            '/me',
            [AuthController::class, 'updateProfile']
        );

        Route::put(
            '/me/password',
            [AuthController::class, 'updatePassword']
        );

        // ==================================
        // LOGOUT JWT
        // ==================================

        Route::post(
            '/logout',
            [JwtAuthController::class, 'logout']
        );

        // ==================================
        // BOOKING PELANGGAN
        // ==================================

        Route::get(
            '/bookings',
            [BookingController::class, 'index']
        );

        Route::get(
            '/bookings/{booking}',
            [BookingController::class, 'show']
        );

        Route::post(
            '/bookings',
            [BookingController::class, 'store']
        );

        Route::patch(
            '/bookings/{booking}/cancel',
            [BookingController::class, 'cancel']
        );

        // ==================================
        // REVIEW PELANGGAN
        // ==================================

        Route::get(
            '/reviews',
            [ReviewController::class, 'index']
        );

        Route::get(
            '/reviews/{review}',
            [ReviewController::class, 'show']
        );

        Route::post(
            '/reviews',
            [ReviewController::class, 'store']
        );

        // ==================================
        // FEEDBACK PELANGGAN
        // ==================================

        Route::get(
            '/feedback',
            [FeedbackController::class, 'index']
        );

        Route::get(
            '/feedback/{feedback}',
            [FeedbackController::class, 'show']
        );

        Route::post(
            '/feedback',
            [FeedbackController::class, 'store']
        );
    });
});
