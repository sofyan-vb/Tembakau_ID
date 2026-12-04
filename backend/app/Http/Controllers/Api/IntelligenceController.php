<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\PenilaianMutuSpk;
use App\Services\SpkDecisionService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Validator;
use Symfony\Component\HttpFoundation\Response;
use Symfony\Component\HttpFoundation\StreamedResponse;

class IntelligenceController extends Controller
{
    public function __construct(
        private readonly SpkDecisionService $spkDecisionService
    ) {}

    public function prediksiMutu(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'warna' => ['required_without:c1_warna'],
            'kekeringan' => ['required_without:c2_kekeringan'],
            'aroma' => ['required_without:c3_aroma'],
            'ketebalan' => ['required_without:c4_kerapian'],
            'c1_warna' => ['nullable', 'integer', 'between:1,5'],
            'c2_kekeringan' => ['nullable', 'integer', 'between:1,5'],
            'c3_aroma' => ['nullable', 'integer', 'between:1,5'],
            'c4_kerapian' => ['nullable', 'integer', 'between:1,5'],
            'id_transaksi_detail' => ['nullable', 'integer', 'exists:transaksi_detail,id'],
            'simpan' => ['nullable', 'boolean'],
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'message' => $validator->errors()->first(),
                'errors' => $validator->errors(),
            ], Response::HTTP_BAD_REQUEST);
        }

        $result = $this->spkDecisionService->prediksiMutuDecisionTree($request->all());

        $mutuAttributes = [
            'c1_warna' => (string) ($request->input('warna') ?? $request->input('c1_warna')),
            'c2_kekeringan' => (string) ($request->input('kekeringan') ?? $request->input('c2_kekeringan')),
            'c3_aroma' => (string) ($request->input('aroma') ?? $request->input('c3_aroma')),
            'c4_kerapian' => (string) ($request->input('ketebalan') ?? $request->input('c4_kerapian')),
            'hasil_ba_mutu' => $result['kelas_mutu'],
            'rekomendasi_grade' => $result['rekomendasi_grade'],
        ];

        if ($request->filled('id_transaksi_detail')) {
            PenilaianMutuSpk::updateOrCreate(
                ['id_transaksi_detail' => (int) $request->input('id_transaksi_detail')],
                $mutuAttributes
            );
        } elseif ($request->boolean('simpan')) {
            PenilaianMutuSpk::create($mutuAttributes);
        }

        return response()->json([
            'status' => 'success',
            'data' => $result,
        ]);
    }

    public function hitungGrade(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'c1_warna' => ['required', 'integer', 'between:1,5'],
            'c2_kekeringan' => ['required', 'integer', 'between:1,5'],
            'c3_aroma' => ['required', 'integer', 'between:1,5'],
            'c4_kerapian' => ['required', 'integer', 'between:1,5'],
            'id_transaksi_detail' => ['nullable', 'integer', 'exists:transaksi_detail,id'],
            'simpan' => ['nullable', 'boolean'],
        ], [
            'between' => 'Skor penilaian kriteria harus berada di antara 1 sampai 5.',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'message' => $validator->errors()->first(),
                'errors' => $validator->errors(),
            ], Response::HTTP_BAD_REQUEST);
        }

        $c1 = (int) $request->input('c1_warna');
        $c2 = (int) $request->input('c2_kekeringan');
        $c3 = (int) $request->input('c3_aroma');
        $c4 = (int) $request->input('c4_kerapian');

        $result = $this->spkDecisionService->hitungFuzzyAhp($c1, $c2, $c3, $c4);

        $spkAttributes = [
            'c1_warna' => (string) $c1,
            'c2_kekeringan' => (string) $c2,
            'c3_aroma' => (string) $c3,
            'c4_kerapian' => (string) $c4,
            'skor_fuzzy_ahp' => $result['skor_fuzzy_ahp'],
            'rekomendasi_grade' => $result['rekomendasi_grade'],
        ];

        if ($request->filled('id_transaksi_detail')) {
            PenilaianMutuSpk::updateOrCreate(
                ['id_transaksi_detail' => (int) $request->input('id_transaksi_detail')],
                $spkAttributes
            );
        } elseif ($request->boolean('simpan')) {
            PenilaianMutuSpk::create($spkAttributes);
        }

        return response()->json([
            'status' => 'success',
            'data' => $result,
        ]);
    }

    public function exportDataset(Request $request): JsonResponse|StreamedResponse
    {
        $format = strtolower((string) $request->query('format', 'json'));

        $rows = DB::table('transaksi_detail as td')
            ->join('transaksi as t', 't.id', '=', 'td.id_transaksi')
            ->join('mitra_bandol as mb', 'mb.id', '=', 't.id_bandol')
            ->leftJoin('master_grade as mg', 'mg.id', '=', 'td.id_grade')
            ->leftJoin('penilaian_mutu_spk as pms', 'pms.id_transaksi_detail', '=', 'td.id')
            ->orderByDesc('t.tanggal_waktu')
            ->orderBy('td.id')
            ->select([
                't.no_nota',
                't.tanggal_waktu',
                'mb.barcode_id as barcode_bandol',
                'mb.nama_bandol',
                'mb.asal_daerah',
                'td.kode_tali',
                'mg.nama_grade',
                'td.harga_per_kg',
                'td.berat_kotor_kg',
                'td.potongan_kg',
                'td.berat_bersih_kg',
                'td.subtotal',
                'pms.c1_warna',
                'pms.c2_kekeringan',
                'pms.c3_aroma',
                'pms.c4_kerapian',
                'pms.hasil_ba_mutu',
                'pms.skor_fuzzy_ahp',
                'pms.rekomendasi_grade',
            ])
            ->get()
            ->map(static fn (object $row): array => [
                'no_nota' => $row->no_nota,
                'tanggal_waktu' => (string) $row->tanggal_waktu,
                'barcode_bandol' => $row->barcode_bandol,
                'nama_bandol' => $row->nama_bandol,
                'asal_daerah' => $row->asal_daerah,
                'kode_tali' => $row->kode_tali,
                'nama_grade' => $row->nama_grade ?? 'Custom',
                'harga_per_kg' => (int) $row->harga_per_kg,
                'berat_kotor_kg' => round((float) $row->berat_kotor_kg, 2),
                'potongan_kg' => round((float) $row->potongan_kg, 2),
                'berat_bersih_kg' => round((float) $row->berat_bersih_kg, 2),
                'subtotal' => (int) $row->subtotal,
                'c1_warna' => $row->c1_warna,
                'c2_kekeringan' => $row->c2_kekeringan,
                'c3_aroma' => $row->c3_aroma,
                'c4_kerapian' => $row->c4_kerapian,
                'hasil_ba_mutu' => $row->hasil_ba_mutu,
                'skor_fuzzy_ahp' => $row->skor_fuzzy_ahp !== null ? round((float) $row->skor_fuzzy_ahp, 4) : null,
                'rekomendasi_grade' => $row->rekomendasi_grade,
            ])
            ->values()
            ->all();

        if ($format === 'csv') {
            $filename = 'tembakauid_dataset_'.now('Asia/Jakarta')->format('Ymd_His').'.csv';

            return response()->streamDownload(function () use ($rows): void {
                $handle = fopen('php://output', 'w');
                if ($handle === false) {
                    return;
                }

                // UTF-8 BOM for Excel compatibility
                fwrite($handle, "\xEF\xBB\xBF");

                $headers = [
                    'no_nota',
                    'tanggal_waktu',
                    'barcode_bandol',
                    'nama_bandol',
                    'asal_daerah',
                    'kode_tali',
                    'nama_grade',
                    'harga_per_kg',
                    'berat_kotor_kg',
                    'potongan_kg',
                    'berat_bersih_kg',
                    'subtotal',
                    'c1_warna',
                    'c2_kekeringan',
                    'c3_aroma',
                    'c4_kerapian',
                    'hasil_ba_mutu',
                    'skor_fuzzy_ahp',
                    'rekomendasi_grade',
                ];
                fputcsv($handle, $headers);

                foreach ($rows as $row) {
                    fputcsv($handle, array_values($row));
                }

                fclose($handle);
            }, $filename, [
                'Content-Type' => 'text/csv; charset=UTF-8',
            ]);
        }

        return response()->json([
            'status' => 'success',
            'total_records' => count($rows),
            'data' => $rows,
        ]);
    }
}
