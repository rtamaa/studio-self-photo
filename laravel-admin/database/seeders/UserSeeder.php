<?php

namespace Database\Seeders;

use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;
use Spatie\Permission\Models\Role;
use Spatie\Permission\PermissionRegistrar;

class UserSeeder extends Seeder
{
    public function run(): void
    {
        // =========================
        // CLEAR PERMISSION CACHE (ADDED SAFETY)
        // =========================
        app(PermissionRegistrar::class)->forgetCachedPermissions();

        // =========================
        // CREATE ROLES FIRST
        // =========================
        Role::firstOrCreate(['name' => 'admin', 'guard_name' => 'web']);
        Role::firstOrCreate(['name' => 'user', 'guard_name' => 'web']);

        // =========================
        // ADMIN USER
        // =========================
        $admin = User::updateOrCreate(
            ['email' => 'admin@studiophoto.com'],
            [
                'name' => 'Admin',
                'password' => Hash::make('password'),
            ]
        );

        $admin->assignRole('admin');

        // =========================
        // NORMAL USER
        // =========================
        $user = User::updateOrCreate(
            ['email' => 'user@example.com'],
            [
                'name' => 'User Biasa',
                'password' => Hash::make('password'),
            ]
        );

        $user->assignRole('user');

        // =========================
        // SAFETY FIX (ADDED)
        // =========================
        app(PermissionRegistrar::class)->forgetCachedPermissions();
    }
}