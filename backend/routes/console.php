<?php

use App\Models\User;
use Illuminate\Foundation\Inspiring;
use Illuminate\Support\Facades\Artisan;

Artisan::command('inspire', function () {
    $this->comment(Inspiring::quote());
})->purpose('Display an inspiring quote');

Artisan::command('app:bootstrap', function (): int {
    $this->call('migrate', ['--force' => true]);

    if (User::query()->count() === 0) {
        $this->info('Tabel users masih kosong, menjalankan DatabaseSeeder awal...');
        $this->call('db:seed', ['--force' => true]);
    } else {
        $this->info('Tabel users sudah terisi, seeding awal dilewati.');
    }

    return self::SUCCESS;
})->purpose('Menjalankan migrasi database dan seeding awal jika tabel users masih kosong');
