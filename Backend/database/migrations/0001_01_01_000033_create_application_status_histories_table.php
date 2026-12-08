<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('application_status_histories', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('pawn_application_id')->constrained()->cascadeOnDelete();
            $table->string('status')->index();
            $table->string('title');
            $table->text('note')->nullable();
            $table->foreignId('changed_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamps();

            // Nama eksplisit: nama default Laravel melebihi batas 64 karakter MySQL.
            $table->index(['pawn_application_id', 'created_at'], 'app_status_hist_app_created_idx');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('application_status_histories');
    }
};
