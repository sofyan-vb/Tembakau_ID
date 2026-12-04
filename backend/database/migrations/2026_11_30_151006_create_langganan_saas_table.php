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
        Schema::create('langganan_saas', function (Blueprint $table) {
            $table->id();
            $table->string('nama_gudang', 100);
            $table->string('nama_paket', 100)->default('Premium Enterprise');
            $table->boolean('status_aktif')->default(true);
            $table->integer('kuota_baris_maks')->default(10000);
            $table->date('berlaku_hingga');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('langganan_saas');
    }
};
