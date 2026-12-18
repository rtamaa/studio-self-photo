<?php

namespace App\Providers;

use App\Policies\ActivityPolicy;
use App\Http\Controllers\Auth\AdminLogoutController;
use Filament\Actions\MountableAction;
use Filament\Http\Controllers\Auth\LogoutController;
use Filament\Notifications\Livewire\Notifications;
use Filament\Notifications\Notification;
use Filament\Pages\Page;
use Filament\Support\Enums\Alignment;
use Filament\Support\Enums\VerticalAlignment;
use Illuminate\Support\Facades\Gate;
use Illuminate\Support\ServiceProvider;
use Illuminate\Validation\ValidationException;
use Spatie\Activitylog\Models\Activity;

class AppServiceProvider extends ServiceProvider
{
    /**
     * Register any application services.
     */
    public function register(): void
    {
        /*
        |--------------------------------------------------------------------------
        | CUSTOM FILAMENT ADMIN LOGOUT
        |--------------------------------------------------------------------------
        |
        | Mengganti controller logout bawaan Filament
        | dengan controller khusus admin.
        |
        | Tujuannya agar logout dari guard admin
        | tidak menghapus session pelanggan (guard web).
        |
        */

        $this->app->bind(
            LogoutController::class,
            AdminLogoutController::class
        );
    }

    /**
     * Bootstrap any application services.
     */
    public function boot(): void
    {
        // Activity Log Policy
        Gate::policy(Activity::class, ActivityPolicy::class);

        // Pengaturan posisi tombol form Filament
        Page::formActionsAlignment(Alignment::Right);

        // Pengaturan posisi notifikasi Filament
        Notifications::alignment(Alignment::End);
        Notifications::verticalAlignment(VerticalAlignment::End);

        // Menampilkan notifikasi ketika validasi gagal
        Page::$reportValidationErrorUsing = function (
            ValidationException $exception
        ) {
            Notification::make()
                ->title($exception->getMessage())
                ->danger()
                ->send();
        };

        // Pengaturan posisi tombol modal Filament
        MountableAction::configureUsing(
            function (MountableAction $action) {
                $action->modalFooterActionsAlignment(
                    Alignment::Right
                );
            }
        );
    }
}
