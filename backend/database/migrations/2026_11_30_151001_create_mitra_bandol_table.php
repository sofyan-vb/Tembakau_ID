<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::create('mitra_bandol', function (Blueprint $table) {
            $table->id();
            $table->string('barcode_id', 30)->unique();
            $table->string('nama_bandol', 100);
            $table->string('no_hp', 25)->nullable();
            $table->string('asal_daerah', 100)->nullable();
            $table->timestamp('created_at')->useCurrent();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('mitra_bandol');
    }
};
