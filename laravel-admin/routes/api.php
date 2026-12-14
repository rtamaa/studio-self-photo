
<?php

use Illuminate\Support\Facades\Route;

use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\BookingController;
use App\Http\Controllers\Api\PackageController;
use App\Http\Controllers\Api\ReviewController;
use App\Http\Controllers\Api\FeedbackController;
use App\Http\Controllers\Api\PaymentSettingController;

/*
|--------------------------------------------------------------------------
| PUBLIC ROUTES
|--------------------------------------------------------------------------
*/

// Autentikasi pelanggan
Route::post('/login', [AuthController::class, 'login']);
Route::post('/register', [AuthController::class, 'register']);

// Paket foto dan ketersediaan jadwal
Route::get('/packages', [PackageController::class, 'index']);
Route::get('/packages/{id}', [PackageController::class, 'show']);
Route::get(
    '/packages/{id}/available-slots',
    [PackageController::class, 'availableSlots']
);

// Informasi pembayaran transfer manual
Route::get(
    '/payment-settings',
    [PaymentSettingController::class, 'index']
);

/*
|--------------------------------------------------------------------------
| PROTECTED ROUTES - LARAVEL SANCTUM
|--------------------------------------------------------------------------
*/

Route::middleware('auth:sanctum')->group(function () {

    /*
    |--------------------------------------------------------------------------
    | AUTHENTICATION AND PROFILE
    |--------------------------------------------------------------------------
    */

    Route::post('/logout', [AuthController::class, 'logout']);

    Route::get('/me', [AuthController::class, 'me']);

    Route::put('/me', [AuthController::class, 'updateProfile']);

    Route::put(
        '/me/password',
        [AuthController::class, 'updatePassword']
    );

    /*
    |--------------------------------------------------------------------------
    | CUSTOMER BOOKINGS
    |--------------------------------------------------------------------------
    */

    Route::get('/bookings', [BookingController::class, 'index']);

    Route::get(
        '/bookings/{booking}',
        [BookingController::class, 'show']
    );

    Route::post('/bookings', [BookingController::class, 'store']);

    Route::patch(
        '/bookings/{booking}/cancel',
        [BookingController::class, 'cancel']
    );

    /*
    |--------------------------------------------------------------------------
    | CUSTOMER REVIEWS
    |--------------------------------------------------------------------------
    */

    Route::get('/reviews', [ReviewController::class, 'index']);

    Route::get(
        '/reviews/{review}',
        [ReviewController::class, 'show']
    );

    Route::post('/reviews', [ReviewController::class, 'store']);

    /*
    |--------------------------------------------------------------------------
    | CUSTOMER FEEDBACK
    |--------------------------------------------------------------------------
    */

    Route::get('/feedback', [FeedbackController::class, 'index']);

    Route::get(
        '/feedback/{feedback}',
        [FeedbackController::class, 'show']
    );

    Route::post('/feedback', [FeedbackController::class, 'store']);

    /*
    |--------------------------------------------------------------------------
    | ADMIN BOOKINGS
    |--------------------------------------------------------------------------
    | Controller memeriksa role admin sebelum menampilkan data.
    */

    Route::get(
        '/admin/bookings',
        [BookingController::class, 'adminIndex']
    );
});
