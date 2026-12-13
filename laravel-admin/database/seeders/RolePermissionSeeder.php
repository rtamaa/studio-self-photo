<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use Spatie\Permission\Models\Role;
use Spatie\Permission\Models\Permission;
use Spatie\Permission\PermissionRegistrar;

class RolePermissionSeeder extends Seeder
{
    public function run(): void
    {
        app(PermissionRegistrar::class)->forgetCachedPermissions();

        /*
        |----------------------------------
        | SAFE ROLES (NO UPDATE MASSAL!)
        |----------------------------------
        */

        $admin = Role::firstOrCreate([
            'name' => 'admin',
            'guard_name' => 'web',
        ]);

        $user = Role::firstOrCreate([
            'name' => 'user',
            'guard_name' => 'web',
        ]);

        /*
        |----------------------------------
        | PERMISSIONS (SAFE CREATE ONLY)
        |----------------------------------
        */

        $permissions = [

            // Booking
            'view_booking',
            'view_any_booking',
            'create_booking',

            // Package
            'view_package',
            'view_any_package',

            // Payment
            'view_payment',
            'view_any_payment',
        ];

        foreach ($permissions as $perm) {
            Permission::firstOrCreate([
                'name' => $perm,
                'guard_name' => 'web',
            ]);
        }

        /*
        |----------------------------------
        | ASSIGN PERMISSIONS
        |----------------------------------
        */

        $admin->syncPermissions(Permission::all());

        $user->syncPermissions([
            'view_booking',
            'view_any_booking',
            'create_booking',
            'view_package',
            'view_any_package',
            'view_payment',
            'view_any_payment',
        ]);
    }
}