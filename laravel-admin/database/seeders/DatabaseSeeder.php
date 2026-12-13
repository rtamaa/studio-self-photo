<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        $this->call([
            RolePermissionSeeder::class,
            UserSeeder::class,     // User admin & user biasa
            RoomSeeder::class,     // Room Studio A, B, C
            PackageSeeder::class,  // Paket foto
        ]);
    }
}