<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('label_karung', function (Blueprint $table) {
            $table->decimal('berat_kotor_kg', 10, 2)->nullable()->change();
            $table->decimal('berat_bersih_kg', 10, 2)->nullable()->change();
            $table->bigInteger('subtotal')->nullable()->change();
        });
    }

    public function down(): void
    {
        Schema::table('label_karung', function (Blueprint $table) {
            $table->decimal('berat_kotor_kg', 10, 2)->nullable(false)->change();
            $table->decimal('berat_bersih_kg', 10, 2)->nullable(false)->change();
            $table->bigInteger('subtotal')->nullable(false)->change();
        });
    }
};
