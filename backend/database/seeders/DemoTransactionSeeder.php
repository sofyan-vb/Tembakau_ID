<?php

namespace Database\Seeders;

use App\Models\MasterGrade;
use App\Models\MitraBandol;
use App\Models\PenilaianMutuSpk;
use App\Models\Transaksi;
use App\Models\TransaksiDetail;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;

/**
 * Seeder khusus pengujian otomatis (Unit/Feature tests) untuk mengisi contoh mitra & transaksi.
 * Tidak dijalankan pada DatabaseSeeder instalasi awal agar aplikasi tetap mulai dari nol.
 */
class DemoTransactionSeeder extends Seeder
{
    public function run(): void
    {
        $this->call(DatabaseSeeder::class);

        DB::transaction(function (): void {
            $petugas = User::where('username', 'petugas')->firstOrFail();
            $gradeA = MasterGrade::where('kode_tali', 'TL-A01')->firstOrFail();
            $gradeB = MasterGrade::where('kode_tali', 'TL-B01')->firstOrFail();
            $gradeC = MasterGrade::where('kode_tali', 'TL-C01')->firstOrFail();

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

            if (Transaksi::count() > 0) {
                return;
            }

            $now = Carbon::now('Asia/Jakarta');
            $potongan = (float) config('tembakau.potongan_per_karung_kg', 2.00);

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
                        'Grade A' => ['5', '4', '5', '4', 'Mutu Tinggi', 0.8740],
                        'Grade B' => ['4', '3', '4', '3', 'Mutu Sedang', 0.7200],
                        default => ['2', '3', '2', '2', 'Mutu Standar', 0.4800],
                    };

                    PenilaianMutuSpk::create([
                        'id_transaksi_detail' => $detail->id,
                        'c1_warna' => $scoreProfile[0],
                        'c2_kekeringan' => $scoreProfile[1],
                        'c3_aroma' => $scoreProfile[2],
                        'c4_kerapian' => $scoreProfile[3],
                        'hasil_ba_mutu' => $scoreProfile[4],
                        'skor_fuzzy_ahp' => $scoreProfile[5],
                        'rekomendasi_grade' => $row['grade']->nama_grade,
                    ]);
                }
            }
        });
    }
}
