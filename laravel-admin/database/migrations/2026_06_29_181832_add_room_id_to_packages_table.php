<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('packages', function (Blueprint $table) {

            // =========================
            // ROOM RELATION (OPTION B FIX)
            // =========================
            $table->foreignId('room_id')
                ->nullable()
                ->after('name')
                ->constrained('rooms')
                ->nullOnDelete();

            // =========================
            // PERFORMANCE OPTIMIZATION (IMPORTANT FOR BOOKING SYSTEM)
            // =========================
            $table->index('room_id');
        });
    }

    public function down(): void
    {
        Schema::table('packages', function (Blueprint $table) {

            // drop index dulu (best practice)
            $table->dropIndex(['room_id']);

            // drop foreign key
            $table->dropForeign(['room_id']);

            // drop column
            $table->dropColumn('room_id');
        });
    }
};