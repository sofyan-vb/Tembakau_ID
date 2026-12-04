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
        Schema::create('master_grade', function (Blueprint $table) {
            $table->id();
            $table->string('kode_tali', 30)->unique();
            $table->string('nama_grade', 20);
            $table->integer('harga_per_kg');
            $table->string('keterangan', 150)->nullable();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('master_grade');
    }
};
