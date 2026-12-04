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
        Schema::create('penilaian_mutu_spk', function (Blueprint $table) {
            $table->id();
            $table->foreignId('id_transaksi_detail')->nullable()->constrained('transaksi_detail')->cascadeOnDelete();
            $table->string('c1_warna', 50);
            $table->string('c2_kekeringan', 50);
            $table->string('c3_aroma', 50);
            $table->string('c4_kerapian', 50);
            $table->string('hasil_ba_mutu', 50)->nullable();
            $table->decimal('skor_fuzzy_ahp', 6, 4)->nullable();
            $table->string('rekomendasi_grade', 20)->nullable();
            $table->timestamp('created_at')->useCurrent();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('penilaian_mutu_spk');
    }
};
