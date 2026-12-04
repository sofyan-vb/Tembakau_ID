<?php

namespace Database\Seeders;

use App\Models\LanggananSaas;
use App\Models\MasterGrade;
use App\Models\MitraBandol;
use App\Models\PenilaianMutuSpk;
use App\Models\Transaksi;
use App\Models\TransaksiDetail;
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

            $pemilik = User::updateOrCreate(
                ['username' => 'samsul'],
                [
                    'nama' => 'Bapak Samsul',
                    'password_hash' => Hash::make('password123'),
                    'role' => 'pemilik',
                    'shift' => 'Shift Pagi',
                    'is_active' => true,
                ]
            );

            $petugas = User::updateOrCreate(
                ['username' => 'petugas'],
                [
                    'nama' => 'Petugas Sortir',
                    'password_hash' => Hash::make('password123'),
                    'role' => 'petugas',
                    'shift' => 'Shift Pagi',
                    'is_active' => true,
                ]
            );

            $gradeA = MasterGrade::updateOrCreate(
                ['kode_tali' => 'TL-A01'],
                [
                    'nama_grade' => 'Grade A',
                    'harga_per_kg' => 70000,
                    'keterangan' => 'Daun kuning keemasan, kering merata, aroma khas kuat',
                ]
            );

            $gradeB = MasterGrade::updateOrCreate(
                ['kode_tali' => 'TL-B01'],
                [
                    'nama_grade' => 'Grade B',
                    'harga_per_kg' => 50000,
                    'keterangan' => 'Daun kuning kecoklatan, kekeringan baik, aroma cukup tajam',
                ]
            );

            $gradeC = MasterGrade::updateOrCreate(
                ['kode_tali' => 'TL-C01'],
                [
                    'nama_grade' => 'Grade C',
                    'harga_per_kg' => 40000,
                    'keterangan' => 'Daun campuran/bawah, kekeringan sedang, aroma standar',
                ]
            );

            $masBeni = MitraBandol::updateOrCreate(
                ['barcode_id' => 'BND-0824'],
                [
                    'nama_bandol' => 'Mas Beni',
                    'no_hp' => '081234567801',
                    'asal_daerah' => 'Pamekasan',
                ]
            );

            $pakMat = MitraBandol::updateOrCreate(
                ['barcode_id' => 'BND-0825'],
                [
                    'nama_bandol' => 'Pak Mat',
                    'no_hp' => '081234567802',
                    'asal_daerah' => 'Sumenep',
                ]
            );

            $hajiMansur = MitraBandol::updateOrCreate(
                ['barcode_id' => 'BND-0826'],
                [
                    'nama_bandol' => 'Haji Mansur',
                    'no_hp' => '081234567803',
                    'asal_daerah' => 'Sampang',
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

            if (Transaksi::count() > 0) {
                return;
            }

            $potongan = (float) config('tembakau.potongan_per_karung_kg', 2.00);

            // 12 transaksi tersebar di 7 hari terakhir (H-5 sengaja dikosongkan untuk uji zero-fill grafik)
            $seedTransaksi = [
                ['days_ago' => 6, 'hour' => 9, 'bandol' => $masBeni, 'items' => [[$gradeA, 52.0], [$gradeB, 62.0]]],
                ['days_ago' => 6, 'hour' => 13, 'bandol' => $pakMat, 'items' => [[$gradeB, 82.0], [$gradeC, 72.0]]],
                ['days_ago' => 4, 'hour' => 10, 'bandol' => $hajiMansur, 'items' => [[$gradeA, 102.0], [$gradeA, 92.0]]],
                ['days_ago' => 4, 'hour' => 14, 'bandol' => $masBeni, 'items' => [[$gradeB, 112.0]]],
                ['days_ago' => 3, 'hour' => 8, 'bandol' => $pakMat, 'items' => [[$gradeB, 92.0], [$gradeC, 62.0]]],
                ['days_ago' => 3, 'hour' => 11, 'bandol' => $hajiMansur, 'items' => [[$gradeA, 82.0]]],
                ['days_ago' => 2, 'hour' => 9, 'bandol' => $masBeni, 'items' => [[$gradeA, 72.0], [$gradeB, 82.0]]],
                ['days_ago' => 2, 'hour' => 15, 'bandol' => $pakMat, 'items' => [[$gradeC, 102.0]]],
                ['days_ago' => 1, 'hour' => 9, 'bandol' => $hajiMansur, 'items' => [[$gradeA, 122.0], [$gradeB, 102.0]]],
                ['days_ago' => 1, 'hour' => 14, 'bandol' => $masBeni, 'items' => [[$gradeB, 92.0]]],
                ['days_ago' => 0, 'hour' => 8, 'bandol' => $masBeni, 'items' => [[$gradeB, 122.0], [$gradeB, 122.0]]],
                ['days_ago' => 0, 'hour' => 10, 'bandol' => $pakMat, 'items' => [[$gradeA, 82.0], [$gradeC, 102.0]]],
            ];

            $dailySequence = [];

            foreach ($seedTransaksi as $entry) {
                $waktu = $now->copy()->subDays($entry['days_ago'])->setTime($entry['hour'], 15, 0);
                $dateKey = $waktu->format('Ymd');
                $dailySequence[$dateKey] = ($dailySequence[$dateKey] ?? 0) + 1;
                $noNota = sprintf('TBK-%s-%03d', $dateKey, $dailySequence[$dateKey]);

                $totalKotor = 0.0;
                $totalPotongan = 0.0;
                $totalBersih = 0.0;
                $totalHarga = 0;

                $detailRows = [];
                foreach ($entry['items'] as [$grade, $beratKotor]) {
                    $beratBersih = round($beratKotor - $potongan, 2);
                    $subtotal = (int) round($beratBersih * $grade->harga_per_kg);

                    $totalKotor += $beratKotor;
                    $totalPotongan += $potongan;
                    $totalBersih += $beratBersih;
                    $totalHarga += $subtotal;

                    $detailRows[] = [
                        'grade' => $grade,
                        'kode_tali' => $grade->kode_tali,
                        'harga_per_kg' => $grade->harga_per_kg,
                        'berat_kotor_kg' => $beratKotor,
                        'potongan_kg' => $potongan,
                        'berat_bersih_kg' => $beratBersih,
                        'subtotal' => $subtotal,
                    ];
                }

                $transaksi = Transaksi::create([
                    'no_nota' => $noNota,
                    'id_bandol' => $entry['bandol']->id,
                    'id_petugas' => $petugas->id,
                    'tanggal_waktu' => $waktu,
                    'total_kotor_kg' => round($totalKotor, 2),
                    'total_potongan_kg' => round($totalPotongan, 2),
                    'total_bersih_kg' => round($totalBersih, 2),
                    'total_harga' => $totalHarga,
                ]);

                foreach ($detailRows as $row) {
                    $detail = TransaksiDetail::create([
                        'id_transaksi' => $transaksi->id,
                        'id_grade' => $row['grade']->id,
                        'kode_tali' => $row['kode_tali'],
                        'harga_per_kg' => $row['harga_per_kg'],
                        'berat_kotor_kg' => $row['berat_kotor_kg'],
                        'potongan_kg' => $row['potongan_kg'],
                        'berat_bersih_kg' => $row['berat_bersih_kg'],
                        'subtotal' => $row['subtotal'],
                    ]);

                    $scoreProfile = match ($row['grade']->nama_grade) {
                        'Grade A' => ['c1' => '5', 'c2' => '4', 'c3' => '5', 'c4' => '4', 'mutu' => 'Mutu Tinggi', 'skor' => 0.8740],
                        'Grade B' => ['c1' => '4', 'c2' => '3', 'c3' => '4', 'c4' => '3', 'mutu' => 'Mutu Sedang', 'skor' => 0.7200],
                        default => ['c1' => '2', 'c2' => '3', 'c3' => '2', 'c4' => '2', 'mutu' => 'Mutu Standar', 'skor' => 0.4800],
                    };

                    PenilaianMutuSpk::create([
                        'id_transaksi_detail' => $detail->id,
                        'c1_warna' => $scoreProfile['c1'],
                        'c2_kekeringan' => $scoreProfile['c2'],
                        'c3_aroma' => $scoreProfile['c3'],
                        'c4_kerapian' => $scoreProfile['c4'],
                        'hasil_ba_mutu' => $scoreProfile['mutu'],
                        'skor_fuzzy_ahp' => $scoreProfile['skor'],
                        'rekomendasi_grade' => $row['grade']->nama_grade,
                    ]);
                }
            }
        });
    }
}
