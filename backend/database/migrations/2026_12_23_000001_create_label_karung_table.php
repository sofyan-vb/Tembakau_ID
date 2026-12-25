<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('label_karung', function (Blueprint $table) {
            $table->id();
            $table->string('kode_label', 40)->unique();
            $table->foreignId('id_bandol')->constrained('mitra_bandol');
            $table->foreignId('id_grade')->nullable()->constrained('master_grade');
            $table->string('kode_tali', 30);
            $table->integer('harga_per_kg');
            $table->decimal('berat_kotor_kg', 10, 2);
            $table->decimal('potongan_kg', 5, 2)->default(2.00);
            $table->decimal('berat_bersih_kg', 10, 2);
            $table->bigInteger('subtotal');
            $table->unsignedTinyInteger('c1_warna')->nullable();
            $table->unsignedTinyInteger('c2_kekeringan')->nullable();
            $table->unsignedTinyInteger('c3_aroma')->nullable();
            $table->unsignedTinyInteger('c4_kerapian')->nullable();
            $table->string('catatan', 150)->nullable();
            $table->string('status', 20)->default('TERSEDIA')->index();
            $table->foreignId('id_transaksi')->nullable()->constrained('transaksi')->nullOnDelete();
            $table->foreignId('id_creator')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamp('scanned_at')->nullable();
            $table->timestamp('created_at')->useCurrent();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('label_karung');
    }
};
