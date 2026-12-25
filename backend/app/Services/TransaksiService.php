<?php

namespace App\Services;

use App\Models\LabelKarung;
use App\Models\LanggananSaas;
use App\Models\MasterGrade;
use App\Models\MitraBandol;
use App\Models\PenilaianMutuSpk;
use App\Models\Transaksi;
use App\Models\TransaksiDetail;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Support\Facades\DB;
use InvalidArgumentException;

class TransaksiService
{
    public function __construct(
        private readonly SpkDecisionService $spkDecisionService
    ) {}

    /**
     * Menyimpan transaksi timbang dengan penguncian potongan otomatis -2 kg
     * di sisi server dan membungkusnya dalam transaksi ACID.
     *
     * @param  array<int, array<string, mixed>>  $items
     * @return array<string, mixed>
     */
    public function simpanTransaksi(int $idBandol, array $items, User $petugas): array
    {
        $potonganPerKarung = (float) config('tembakau.potongan_per_karung_kg', 2.00);
        $minGross = (float) config('tembakau.berat_kotor_minimum_kg', 2.00);

        $bandol = MitraBandol::findOrFail($idBandol);
        $gradesByKode = MasterGrade::all()->keyBy(static fn (MasterGrade $g) => strtoupper($g->kode_tali));

        return DB::transaction(function () use (
            $bandol,
            $items,
            $petugas,
            $potonganPerKarung,
            $minGross,
            $gradesByKode
        ): array {
            $now = Carbon::now('Asia/Jakarta');
            $noNota = $this->generateNoNota($now);

            $preparedRows = [];
            $seenLabelIds = [];
            $totalKotor = 0.0;
            $totalPotongan = 0.0;
            $totalBersih = 0.0;
            $totalHarga = 0;

            foreach ($items as $index => $item) {
                $beratKotor = round((float) $item['berat_kotor_kg'], 2);
                if ($beratKotor <= $minGross) {
                    throw new InvalidArgumentException(
                        sprintf('Baris ke-%d memiliki berat_kotor_kg (%.2f kg) <= %.2f kg.', $index + 1, $beratKotor, $minGross)
                    );
                }

                $labelKarungId = isset($item['id_label_karung']) && (int) $item['id_label_karung'] > 0
                    ? (int) $item['id_label_karung']
                    : null;

                /** @var LabelKarung|null $lockedLabel */
                $lockedLabel = null;
                if ($labelKarungId !== null) {
                    if (in_array($labelKarungId, $seenLabelIds, true)) {
                        throw new InvalidArgumentException('Satu label barcode karung tidak dapat dimasukkan lebih dari satu kali.');
                    }
                    $seenLabelIds[] = $labelKarungId;

                    $lockedLabel = LabelKarung::query()
                        ->where('id', $labelKarungId)
                        ->lockForUpdate()
                        ->first();

                    if (! $lockedLabel instanceof LabelKarung) {
                        throw new InvalidArgumentException('Label barcode karung tidak ditemukan.');
                    }

                    if ($lockedLabel->id_bandol !== $bandol->id) {
                        throw new InvalidArgumentException(
                            "Label {$lockedLabel->kode_label} terdaftar untuk mitra bandol berbeda."
                        );
                    }

                    if ($lockedLabel->status === LabelKarung::STATUS_TERPAKAI) {
                        throw new InvalidArgumentException(
                            "Label {$lockedLabel->kode_label} sudah terpakai dan tidak dapat ditimbang ulang."
                        );
                    }
                }

                if ($lockedLabel instanceof LabelKarung) {
                    // Data bandol, grade, harga, & mutu awal bersifat permanen dari stiker barcode;
                    // petugas timbang hanya mengisi berat_kotor_kg.
                    $gradeId = $lockedLabel->id_grade;
                    $kodeTali = $lockedLabel->kode_tali;
                    $hargaPerKg = (int) $lockedLabel->harga_per_kg;

                    $hasLabelMutu = $lockedLabel->c1_warna !== null
                        && $lockedLabel->c2_kekeringan !== null
                        && $lockedLabel->c3_aroma !== null
                        && $lockedLabel->c4_kerapian !== null;

                    $penilaianMutu = $hasLabelMutu ? [
                        'c1_warna' => (int) $lockedLabel->c1_warna,
                        'c2_kekeringan' => (int) $lockedLabel->c2_kekeringan,
                        'c3_aroma' => (int) $lockedLabel->c3_aroma,
                        'c4_kerapian' => (int) $lockedLabel->c4_kerapian,
                    ] : null;
                } else {
                    $kodeTali = trim((string) $item['kode_tali']);
                    /** @var MasterGrade|null $matchedGrade */
                    $matchedGrade = $gradesByKode->get(strtoupper($kodeTali));

                    $hargaPerKg = isset($item['harga_per_kg']) && (int) $item['harga_per_kg'] > 0
                        ? (int) $item['harga_per_kg']
                        : ($matchedGrade?->harga_per_kg ?? 0);

                    $gradeId = $matchedGrade?->id;
                    $penilaianMutu = $item['penilaian_mutu'] ?? null;
                }

                if ($hargaPerKg <= 0) {
                    throw new InvalidArgumentException(
                        sprintf('Harga per kg untuk kode tali %s tidak valid atau tidak ditemukan.', $kodeTali)
                    );
                }

                // Kunci aturan bisnis: abaikan potongan/berat_bersih/subtotal dari klien
                $beratBersih = round($beratKotor - $potonganPerKarung, 2);
                $subtotal = (int) round($beratBersih * $hargaPerKg);

                $totalKotor += $beratKotor;
                $totalPotongan += $potonganPerKarung;
                $totalBersih += $beratBersih;
                $totalHarga += $subtotal;

                $preparedRows[] = [
                    'locked_label' => $lockedLabel,
                    'id_grade' => $gradeId,
                    'kode_tali' => $kodeTali,
                    'harga_per_kg' => $hargaPerKg,
                    'berat_kotor_kg' => $beratKotor,
                    'potongan_kg' => $potonganPerKarung,
                    'berat_bersih_kg' => $beratBersih,
                    'subtotal' => $subtotal,
                    'penilaian_mutu' => $penilaianMutu,
                ];
            }

            $transaksi = Transaksi::create([
                'no_nota' => $noNota,
                'id_bandol' => $bandol->id,
                'id_petugas' => $petugas->id,
                'tanggal_waktu' => $now,
                'total_kotor_kg' => round($totalKotor, 2),
                'total_potongan_kg' => round($totalPotongan, 2),
                'total_bersih_kg' => round($totalBersih, 2),
                'total_harga' => $totalHarga,
            ]);

            foreach ($preparedRows as $row) {
                $lockedLabel = $row['locked_label'];
                if ($lockedLabel instanceof LabelKarung) {
                    $lockedLabel->berat_kotor_kg = $row['berat_kotor_kg'];
                    $lockedLabel->potongan_kg = $row['potongan_kg'];
                    $lockedLabel->berat_bersih_kg = $row['berat_bersih_kg'];
                    $lockedLabel->subtotal = $row['subtotal'];
                    $lockedLabel->status = LabelKarung::STATUS_TERPAKAI;
                    $lockedLabel->id_transaksi = $transaksi->id;
                    $lockedLabel->scanned_at = $now;
                    $lockedLabel->save();
                }

                $detail = TransaksiDetail::create([
                    'id_transaksi' => $transaksi->id,
                    'id_grade' => $row['id_grade'],
                    'kode_tali' => $row['kode_tali'],
                    'harga_per_kg' => $row['harga_per_kg'],
                    'berat_kotor_kg' => $row['berat_kotor_kg'],
                    'potongan_kg' => $row['potongan_kg'],
                    'berat_bersih_kg' => $row['berat_bersih_kg'],
                    'subtotal' => $row['subtotal'],
                ]);

                if (is_array($row['penilaian_mutu'])) {
                    $c1 = (int) $row['penilaian_mutu']['c1_warna'];
                    $c2 = (int) $row['penilaian_mutu']['c2_kekeringan'];
                    $c3 = (int) $row['penilaian_mutu']['c3_aroma'];
                    $c4 = (int) $row['penilaian_mutu']['c4_kerapian'];

                    $spk = $this->spkDecisionService->hitungFuzzyAhp($c1, $c2, $c3, $c4);
                    $ba = $this->spkDecisionService->prediksiMutuDecisionTree([
                        'c1_warna' => $c1,
                        'c2_kekeringan' => $c2,
                        'c3_aroma' => $c3,
                        'c4_kerapian' => $c4,
                    ]);

                    PenilaianMutuSpk::create([
                        'id_transaksi_detail' => $detail->id,
                        'c1_warna' => (string) $c1,
                        'c2_kekeringan' => (string) $c2,
                        'c3_aroma' => (string) $c3,
                        'c4_kerapian' => (string) $c4,
                        'hasil_ba_mutu' => $ba['kelas_mutu'],
                        'skor_fuzzy_ahp' => $spk['skor_fuzzy_ahp'],
                        'rekomendasi_grade' => $spk['rekomendasi_grade'],
                    ]);
                }
            }

            return [
                'id_transaksi' => $transaksi->id,
                'no_nota' => $transaksi->no_nota,
                'nama_bandol' => $bandol->nama_bandol,
                'total_kotor_kg' => round((float) $transaksi->total_kotor_kg, 2),
                'total_potongan_kg' => round((float) $transaksi->total_potongan_kg, 2),
                'total_bersih_kg' => round((float) $transaksi->total_bersih_kg, 2),
                'total_harga' => (int) $transaksi->total_harga,
            ];
        });
    }

    /**
     * Mengembalikan detail lengkap nota transaksi siap cetak printer termal/browser.
     *
     * @return array<string, mixed>|null
     */
    public function getNotaTransaksi(int $idTransaksi): ?array
    {
        $transaksi = Transaksi::with(['bandol', 'petugas', 'details.grade'])
            ->find($idTransaksi);

        if (! $transaksi instanceof Transaksi) {
            return null;
        }

        $langganan = LanggananSaas::first();

        $items = $transaksi->details->values()->map(static function (TransaksiDetail $detail, int $idx): array {
            return [
                'no' => $idx + 1,
                'id_detail' => $detail->id,
                'kode_tali' => $detail->kode_tali,
                'nama_grade' => $detail->grade?->nama_grade ?? 'Custom',
                'harga_per_kg' => (int) $detail->harga_per_kg,
                'berat_kotor_kg' => round((float) $detail->berat_kotor_kg, 2),
                'potongan_kg' => round((float) $detail->potongan_kg, 2),
                'berat_bersih_kg' => round((float) $detail->berat_bersih_kg, 2),
                'subtotal' => (int) $detail->subtotal,
            ];
        })->all();

        return [
            'id_transaksi' => $transaksi->id,
            'no_nota' => $transaksi->no_nota,
            'nama_gudang' => $langganan?->nama_gudang ?? 'Gudang TembakauID',
            'tanggal_waktu' => $transaksi->tanggal_waktu->setTimezone('Asia/Jakarta')->format('Y-m-d H:i:s'),
            'tanggal_cetak' => $transaksi->tanggal_waktu->setTimezone('Asia/Jakarta')->format('d/m/Y H:i').' WIB',
            'petugas' => [
                'id' => $transaksi->petugas?->id,
                'nama' => $transaksi->petugas?->nama,
                'shift' => $transaksi->petugas?->shift,
            ],
            'bandol' => [
                'id' => $transaksi->bandol?->id,
                'barcode_id' => $transaksi->bandol?->barcode_id,
                'nama_bandol' => $transaksi->bandol?->nama_bandol,
                'no_hp' => $transaksi->bandol?->no_hp,
                'asal_daerah' => $transaksi->bandol?->asal_daerah,
            ],
            'items' => $items,
            'ringkasan' => [
                'jumlah_karung' => count($items),
                'total_kotor_kg' => round((float) $transaksi->total_kotor_kg, 2),
                'total_potongan_kg' => round((float) $transaksi->total_potongan_kg, 2),
                'total_bersih_kg' => round((float) $transaksi->total_bersih_kg, 2),
                'total_harga' => (int) $transaksi->total_harga,
            ],
        ];
    }

    /**
     * Menghapus transaksi beserta detail timbangan dan penilaian SPK terkait secara ACID.
     */
    public function hapusTransaksi(int $idTransaksi): bool
    {
        return DB::transaction(function () use ($idTransaksi): bool {
            $transaksi = Transaksi::find($idTransaksi);
            if (! $transaksi instanceof Transaksi) {
                return false;
            }

            $detailIds = TransaksiDetail::where('id_transaksi', $transaksi->id)->pluck('id');
            if ($detailIds->isNotEmpty()) {
                PenilaianMutuSpk::whereIn('id_transaksi_detail', $detailIds)->delete();
            }
            LabelKarung::where('id_transaksi', $transaksi->id)->update([
                'status' => LabelKarung::STATUS_TERSEDIA,
                'id_transaksi' => null,
                'scanned_at' => null,
                'berat_kotor_kg' => null,
                'berat_bersih_kg' => null,
                'subtotal' => null,
            ]);
            TransaksiDetail::where('id_transaksi', $transaksi->id)->delete();
            $transaksi->delete();

            return true;
        });
    }

    private function generateNoNota(Carbon $now): string
    {
        $prefix = sprintf('%s-%s-', config('tembakau.nota_prefix', 'TBK'), $now->format('Ymd'));

        $latestNota = Transaksi::query()
            ->where('no_nota', 'like', $prefix.'%')
            ->orderByDesc('id')
            ->lockForUpdate()
            ->value('no_nota');

        $nextNumber = 1;
        if (is_string($latestNota) && str_starts_with($latestNota, $prefix)) {
            $suffix = (int) substr($latestNota, strlen($prefix));
            $nextNumber = $suffix + 1;
        }

        return sprintf('%s%03d', $prefix, $nextNumber);
    }
}
