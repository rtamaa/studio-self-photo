<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use App\Models\Room;

class RoomSeeder extends Seeder
{
    public function run(): void
    {
        Room::insert([
            [
                'name' => 'Studio A',
                'code' => 'A',
            ],
            [
                'name' => 'Studio B',
                'code' => 'B',
            ],
            [
                'name' => 'Studio C',
                'code' => 'C',
            ],
        ]);
    }
}