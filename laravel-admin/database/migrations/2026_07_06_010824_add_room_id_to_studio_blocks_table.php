<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('studio_blocks', function (Blueprint $table) {
            $table->foreignId('room_id')
                ->nullable()
                ->after('id')
                ->constrained()
                ->nullOnDelete();
        });
    }

    public function down(): void
    {
        Schema::table('studio_blocks', function (Blueprint $table) {
            $table->dropConstrainedForeignId('room_id');
        });
    }
};