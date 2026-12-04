<?php

namespace Database\Seeders;

use App\Models\LanggananSaas;
use App\Models\MasterGrade;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;

class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        DB::transaction(function (): void {
            User::updateOrCreate(
                ['username' => 'admin'],
                [
                    'nama' => 'Administrator Sistem',
                    'password_hash' => Hash::make('password123'),
                    'role' => 'admin',
                    'shift' => 'Full Access',
                    'is_active' => true,
                ]
            );

            User::updateOrCreate(
                ['username' => 'samsul'],
                [
                    'nama' => 'Bapak Samsul',
                    'password_hash' => Hash::make('password123'),
                    'role' => 'pemilik',
                    'shift' => 'Shift Pagi',
                    'is_active' => true,
                ]
            );

            User::updateOrCreate(
                ['username' => 'petugas'],
                [
                    'nama' => 'Petugas Sortir',
                    'password_hash' => Hash::make('password123'),
                    'role' => 'petugas',
                    'shift' => 'Shift Pagi',
                    'is_active' => true,
                ]
            );

            MasterGrade::updateOrCreate(
                ['kode_tali' => 'TL-A01'],
                [
                    'nama_grade' => 'Grade A',
                    'harga_per_kg' => 70000,
                    'keterangan' => 'Daun kuning keemasan, kering merata, aroma khas kuat',
                ]
            );

            MasterGrade::updateOrCreate(
                ['kode_tali' => 'TL-B01'],
                [
                    'nama_grade' => 'Grade B',
                    'harga_per_kg' => 50000,
                    'keterangan' => 'Daun kuning kecoklatan, kekeringan baik, aroma cukup tajam',
                ]
            );

            MasterGrade::updateOrCreate(
                ['kode_tali' => 'TL-C01'],
                [
                    'nama_grade' => 'Grade C',
                    'harga_per_kg' => 40000,
                    'keterangan' => 'Daun campuran/bawah, kekeringan sedang, aroma standar',
                ]
            );

            $now = Carbon::now('Asia/Jakarta');

            LanggananSaas::updateOrCreate(
                ['nama_gudang' => 'Gudang Tembakau Bapak Samsul'],
                [
                    'nama_paket' => 'Premium Enterprise',
                    'status_aktif' => true,
                    'kuota_baris_maks' => 10000,
                    'berlaku_hingga' => $now->copy()->addYear()->toDateString(),
                ]
            );
        });
    }
}
