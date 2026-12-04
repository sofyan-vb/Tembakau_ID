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
        Schema::create('transaksi_detail', function (Blueprint $table) {
            $table->id();
            $table->foreignId('id_transaksi')->constrained('transaksi')->cascadeOnDelete();
            $table->foreignId('id_grade')->nullable()->constrained('master_grade');
            $table->string('kode_tali', 30);
            $table->integer('harga_per_kg');
            $table->decimal('berat_kotor_kg', 10, 2);
            $table->decimal('potongan_kg', 5, 2)->default(2.00);
            $table->decimal('berat_bersih_kg', 10, 2);
            $table->bigInteger('subtotal');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('transaksi_detail');
    }
};
