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
        Schema::create('transaksi', function (Blueprint $table) {
            $table->id();
            $table->string('no_nota', 30)->unique();
            $table->foreignId('id_bandol')->constrained('mitra_bandol');
            $table->foreignId('id_petugas')->constrained('users');
            $table->dateTime('tanggal_waktu')->useCurrent()->index();
            $table->decimal('total_kotor_kg', 10, 2)->default(0);
            $table->decimal('total_potongan_kg', 10, 2)->default(0);
            $table->decimal('total_bersih_kg', 10, 2)->default(0);
            $table->bigInteger('total_harga')->default(0);
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('transaksi');
    }
};
