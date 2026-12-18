<?php

namespace App\Models;

use Illuminate\Foundation\Auth\User as Authenticatable;
use Filament\Models\Contracts\FilamentUser;
use Filament\Panel;
use Spatie\Permission\Traits\HasRoles;
use Laravel\Sanctum\HasApiTokens;
use PHPOpenSourceSaver\JWTAuth\Contracts\JWTSubject;

class User extends Authenticatable implements FilamentUser, JWTSubject
{
    use HasRoles, HasApiTokens;

    // Role dan permission tetap menggunakan web.
    protected $guard_name = 'web';

    protected $fillable = [
        'name',
        'email',
        'phone',
        'password',
    ];

    protected $hidden = [
        'password',
        'remember_token',
    ];

    // ==========================================
    // JWT AUTHENTICATION
    // ==========================================

    public function getJWTIdentifier()
    {
        return $this->getKey();
    }

    /**
     * Fingerprint berubah setiap kali
     * hash password pengguna berubah.
     *
     * Hash password asli tidak dimasukkan
     * ke dalam payload JWT.
     */
    public function getJwtPasswordFingerprint(): string
    {
        return hash_hmac(
            'sha256',
            (string) $this->password,
            (string) config('app.key')
        );
    }

    /**
     * Custom claims JWT.
     */
    public function getJWTCustomClaims()
    {
        return [
            'pwdv' => $this->getJwtPasswordFingerprint(),
        ];
    }

    // ==========================================
    // FILAMENT ACCESS CONTROL
    // ==========================================

    public function canAccessPanel(Panel $panel): bool
    {
        return $panel->getId() === 'admin'
            && $this->hasRole('admin', 'web');
    }

    // ==========================================
    // HELPER
    // ==========================================

    public function isAdmin(): bool
    {
        return $this->hasRole('admin', 'web');
    }
}
