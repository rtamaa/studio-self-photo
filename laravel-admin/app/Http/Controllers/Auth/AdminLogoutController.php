<?php

namespace App\Http\Controllers\Auth;

use App\Http\Controllers\Controller;
use Filament\Facades\Filament;
use Filament\Http\Responses\Auth\Contracts\LogoutResponse;
use Illuminate\Http\Request;

class AdminLogoutController extends Controller
{
    public function __invoke(Request $request): LogoutResponse
    {
        // Logout hanya dari guard admin Filament.
        Filament::auth()->logout();

        // Rotasi session ID tanpa menghapus
        // data login pelanggan.
        $request->session()->migrate(true);

        // Perbarui token CSRF.
        $request->session()->regenerateToken();

        // Gunakan respons logout resmi Filament.
        return app(LogoutResponse::class);
    }
}
