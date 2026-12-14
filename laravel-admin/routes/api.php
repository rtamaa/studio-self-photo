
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

// AUTH (Public)
Route::post('/login', [AuthController::class, 'login']);
Route::post('/register', [AuthController::class, 'register']);

// PACKAGES (Public - sesuai PRD: bisa dilihat tanpa login)
Route::get('/packages', [PackageController::class, 'index']);
Route::get('/packages/{id}', [PackageController::class, 'show']);
Route::get('/packages/{id}/available-slots', [PackageController::class, 'availableSlots']);

// PAYMENT SETTINGS (Public - pembayaran manual)
Route::get('/payment-settings', [PaymentSettingController::class, 'index']);


/*
|--------------------------------------------------------------------------
| PROTECTED ROUTES (AUTH SANCTUM)
|--------------------------------------------------------------------------
*/

Route::middleware('auth:sanctum')->group(function () {

    /*
    |--------------------------
    | AUTH USER
    |--------------------------
    */
    Route::post('/logout', [AuthController::class, 'logout']);
    Route::get('/me', [AuthController::class, 'me']);

    // UPDATE PROFILE
    Route::put('/me', [AuthController::class, 'updateProfile']);

    // UPDATE PASSWORD
    Route::put('/me/password', [AuthController::class, 'updatePassword']);


    /*
    |--------------------------
    | BOOKING (USER)
    |--------------------------
    */
    Route::get('/bookings', [BookingController::class, 'index']);
    Route::get('/bookings/{booking}', [BookingController::class, 'show']);
    Route::post('/bookings', [BookingController::class, 'store']);
    Route::patch('/bookings/{booking}/cancel', [BookingController::class, 'cancel']);


    /*
    |--------------------------
    | REVIEW (USER)
    |--------------------------
    */
    Route::get('/reviews', [ReviewController::class, 'index']);
    Route::get('/reviews/{review}', [ReviewController::class, 'show']);
    Route::post('/reviews', [ReviewController::class, 'store']);


    /*
    |--------------------------
    | FEEDBACK (USER)
    |--------------------------
    */
    Route::get('/feedback', [FeedbackController::class, 'index']);
    Route::get('/feedback/{feedback}', [FeedbackController::class, 'show']);
    Route::post('/feedback', [FeedbackController::class, 'store']);


    /*
    |--------------------------
    | ADMIN BOOKING
    |--------------------------
    */
    Route::get('/admin/bookings', [BookingController::class, 'adminIndex']);
});


/*
|--------------------------------------------------------------------------
| CUSTOMER BOOKING VIA GO SESSION
|--------------------------------------------------------------------------
| Menggunakan token login dari Go API.
| Route Go dipertahankan sementara hingga migrasi selesai.
*/

Route::middleware('auth.go')
    ->prefix('go')
    ->group(function () {

        Route::get('/bookings', [BookingController::class, 'index']);

        Route::post('/bookings', [BookingController::class, 'store']);

        Route::get('/bookings/{booking}', [BookingController::class, 'show']);

        Route::patch(
            '/bookings/{booking}/cancel',
            [BookingController::class, 'cancel']
        );
    });
