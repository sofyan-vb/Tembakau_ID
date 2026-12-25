<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\LabelKarung;
use App\Models\LanggananSaas;
use App\Models\MasterGrade;
use App\Models\MitraBandol;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Validator;
use Symfony\Component\HttpFoundation\Response;

class LabelKarungController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $status = strtoupper(trim((string) $request->query('status', '')));
        $query = trim((string) $request->query('q', ''));

        $labels = LabelKarung::query()
            ->with(['bandol', 'grade', 'transaksi', 'creator'])
            ->when(
                in_array($status, [LabelKarung::STATUS_TERSEDIA, LabelKarung::STATUS_TERPAKAI], true),
                static fn ($builder) => $builder->where('status', $status)
            )
            ->when($query !== '', function ($builder) use ($query): void {
                $builder->where(function ($sub) use ($query): void {
                    $sub->where('kode_label', 'like', "%{$query}%")
                        ->orWhere('kode_tali', 'like', "%{$query}%")
                        ->orWhereHas('bandol', static fn ($b) => $b
                            ->where('nama_bandol', 'like', "%{$query}%")
                            ->orWhere('barcode_id', 'like', "%{$query}%"));
                });
            })
            ->orderByDesc('id')
            ->get();

        $namaGudang = LanggananSaas::first()?->nama_gudang ?? 'Gudang TembakauID';

        return response()->json([
            'status' => 'success',
            'data' => $labels->map(fn (LabelKarung $label): array => $this->formatLabel($label, $namaGudang)),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $minGross = (float) config('tembakau.berat_kotor_minimum_kg', 2.00);
        $potongan = (float) config('tembakau.potongan_per_karung_kg', 2.00);

        $validator = Validator::make($request->all(), [
            'id_bandol' => ['required', 'integer', 'exists:mitra_bandol,id'],
            'kode_tali' => ['required', 'string', 'max:30'],
            'harga_per_kg' => ['nullable', 'integer', 'min:1'],
            'berat_kotor_kg' => ['nullable', 'numeric', "gt:{$minGross}"],
            'kode_label' => ['nullable', 'string', 'max:40', 'unique:label_karung,kode_label'],
            'c1_warna' => ['nullable', 'integer', 'between:1,5'],
            'c2_kekeringan' => ['nullable', 'integer', 'between:1,5'],
            'c3_aroma' => ['nullable', 'integer', 'between:1,5'],
            'c4_kerapian' => ['nullable', 'integer', 'between:1,5'],
            'catatan' => ['nullable', 'string', 'max:150'],
        ], [
            'id_bandol.required' => 'Mitra bandol wajib dipilih.',
            'id_bandol.exists' => 'Mitra bandol tidak ditemukan.',
            'kode_tali.required' => 'Kode tali / grade wajib dipilih.',
            'berat_kotor_kg.gt' => 'Berat kotor karung harus lebih besar dari 2 kg.',
            'kode_label.unique' => 'Kode label barcode tersebut sudah terdaftar.',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'message' => $validator->errors()->first(),
                'errors' => $validator->errors(),
            ], Response::HTTP_BAD_REQUEST);
        }

        $validated = $validator->validated();
        $bandol = MitraBandol::findOrFail((int) $validated['id_bandol']);
        $kodeTali = strtoupper(trim((string) $validated['kode_tali']));
        $grade = MasterGrade::whereRaw('UPPER(kode_tali) = ?', [$kodeTali])->first();

        $hargaPerKg = isset($validated['harga_per_kg']) && (int) $validated['harga_per_kg'] > 0
            ? (int) $validated['harga_per_kg']
            : ($grade?->harga_per_kg ?? 0);

        if ($hargaPerKg <= 0) {
            return response()->json([
                'status' => 'error',
                'message' => "Harga per kg untuk kode tali {$kodeTali} tidak valid atau belum terdaftar.",
            ], Response::HTTP_BAD_REQUEST);
        }

        $rawBerat = $validated['berat_kotor_kg'] ?? null;
        $beratKotor = $rawBerat !== null ? round((float) $rawBerat, 2) : null;
        $beratBersih = $beratKotor !== null ? round($beratKotor - $potongan, 2) : null;
        $subtotal = $beratBersih !== null ? (int) round($beratBersih * $hargaPerKg) : null;

        /** @var User|null $actor */
        $actor = $request->user();

        $label = DB::transaction(function () use (
            $validated,
            $bandol,
            $grade,
            $kodeTali,
            $hargaPerKg,
            $beratKotor,
            $potongan,
            $beratBersih,
            $subtotal,
            $actor
        ): LabelKarung {
            $kodeLabel = isset($validated['kode_label']) && trim((string) $validated['kode_label']) !== ''
                ? strtoupper(trim((string) $validated['kode_label']))
                : $this->generateKodeLabel();

            return LabelKarung::create([
                'kode_label' => $kodeLabel,
                'id_bandol' => $bandol->id,
                'id_grade' => $grade?->id,
                'kode_tali' => $grade?->kode_tali ?? $kodeTali,
                'harga_per_kg' => $hargaPerKg,
                'berat_kotor_kg' => $beratKotor,
                'potongan_kg' => $potongan,
                'berat_bersih_kg' => $beratBersih,
                'subtotal' => $subtotal,
                'c1_warna' => $validated['c1_warna'] ?? null,
                'c2_kekeringan' => $validated['c2_kekeringan'] ?? null,
                'c3_aroma' => $validated['c3_aroma'] ?? null,
                'c4_kerapian' => $validated['c4_kerapian'] ?? null,
                'catatan' => isset($validated['catatan']) && trim((string) $validated['catatan']) !== ''
                    ? trim((string) $validated['catatan'])
                    : null,
                'status' => LabelKarung::STATUS_TERSEDIA,
                'id_creator' => $actor?->id,
            ]);
        });

        $label->load(['bandol', 'grade', 'transaksi', 'creator']);
        $namaGudang = LanggananSaas::first()?->nama_gudang ?? 'Gudang TembakauID';

        return response()->json([
            'status' => 'success',
            'message' => "Barcode karung {$label->kode_label} berhasil dibuat.",
            'data' => $this->formatLabel($label, $namaGudang),
        ], Response::HTTP_CREATED);
    }

    public function scan(string $kodeLabel): JsonResponse
    {
        $normalized = strtoupper(trim($kodeLabel));

        $label = LabelKarung::query()
            ->with(['bandol', 'grade', 'transaksi', 'creator'])
            ->whereRaw('UPPER(kode_label) = ?', [$normalized])
            ->first();

        if (! $label instanceof LabelKarung) {
            return response()->json([
                'status' => 'error',
                'message' => "Label barcode karung {$kodeLabel} tidak ditemukan.",
            ], Response::HTTP_NOT_FOUND);
        }

        if ($label->status === LabelKarung::STATUS_TERPAKAI) {
            $notaInfo = $label->transaksi?->no_nota
                ? " pada nota {$label->transaksi->no_nota}"
                : '';

            return response()->json([
                'status' => 'error',
                'message' => "Barcode {$label->kode_label} sudah terpakai{$notaInfo} dan tidak dapat di-scan ulang.",
            ], Response::HTTP_CONFLICT);
        }

        $namaGudang = LanggananSaas::first()?->nama_gudang ?? 'Gudang TembakauID';

        return response()->json([
            'status' => 'success',
            'message' => "Barcode karung {$label->kode_label} siap ditimbang.",
            'data' => $this->formatLabel($label, $namaGudang),
        ]);
    }

    public function destroy(int $id): JsonResponse
    {
        $label = LabelKarung::find($id);
        if (! $label instanceof LabelKarung) {
            return response()->json([
                'status' => 'error',
                'message' => 'Label barcode karung tidak ditemukan.',
            ], Response::HTTP_NOT_FOUND);
        }

        if ($label->status === LabelKarung::STATUS_TERPAKAI) {
            return response()->json([
                'status' => 'error',
                'message' => "Label {$label->kode_label} sudah dipakai dalam transaksi dan tidak dapat dihapus.",
            ], Response::HTTP_CONFLICT);
        }

        $label->delete();

        return response()->json([
            'status' => 'success',
            'message' => "Label {$label->kode_label} berhasil dihapus.",
        ]);
    }

    /**
     * @return array<string, mixed>
     */
    private function formatLabel(LabelKarung $label, string $namaGudang): array
    {
        $hasMutu = $label->c1_warna !== null
            && $label->c2_kekeringan !== null
            && $label->c3_aroma !== null
            && $label->c4_kerapian !== null;

        return [
            'id' => $label->id,
            'kode_label' => $label->kode_label,
            'nama_gudang' => $namaGudang,
            'id_bandol' => $label->id_bandol,
            'id_grade' => $label->id_grade,
            'kode_tali' => $label->kode_tali,
            'nama_grade' => $label->grade?->nama_grade ?? 'Custom',
            'harga_per_kg' => (int) $label->harga_per_kg,
            'berat_kotor_kg' => $label->berat_kotor_kg !== null ? round((float) $label->berat_kotor_kg, 2) : null,
            'potongan_kg' => round((float) $label->potongan_kg, 2),
            'berat_bersih_kg' => $label->berat_bersih_kg !== null ? round((float) $label->berat_bersih_kg, 2) : null,
            'subtotal' => $label->subtotal !== null ? (int) $label->subtotal : null,
            'penilaian_mutu' => $hasMutu ? [
                'c1_warna' => $label->c1_warna,
                'c2_kekeringan' => $label->c2_kekeringan,
                'c3_aroma' => $label->c3_aroma,
                'c4_kerapian' => $label->c4_kerapian,
            ] : null,
            'catatan' => $label->catatan,
            'status' => $label->status,
            'id_transaksi' => $label->id_transaksi,
            'no_nota' => $label->transaksi?->no_nota,
            'scanned_at' => $label->scanned_at?->setTimezone('Asia/Jakarta')->format('Y-m-d H:i:s'),
            'created_at' => $label->created_at?->setTimezone('Asia/Jakarta')->format('d/m/Y H:i').' WIB',
            'created_by' => $label->creator?->nama,
            'bandol' => [
                'id' => $label->bandol?->id ?? $label->id_bandol,
                'barcode_id' => $label->bandol?->barcode_id ?? '',
                'nama_bandol' => $label->bandol?->nama_bandol ?? '',
                'no_hp' => $label->bandol?->no_hp,
                'asal_daerah' => $label->bandol?->asal_daerah,
            ],
        ];
    }

    private function generateKodeLabel(): string
    {
        $now = Carbon::now('Asia/Jakarta');
        $prefix = sprintf('KRN-%s-', $now->format('Ymd'));

        $latest = LabelKarung::query()
            ->where('kode_label', 'like', $prefix.'%')
            ->orderByDesc('id')
            ->lockForUpdate()
            ->value('kode_label');

        $seq = 1;
        if (is_string($latest) && str_starts_with($latest, $prefix)) {
            $seq = (int) substr($latest, strlen($prefix)) + 1;
        }

        do {
            $candidate = sprintf('%s%03d', $prefix, $seq);
            $exists = LabelKarung::where('kode_label', $candidate)->exists();
            $seq++;
        } while ($exists);

        return $candidate;
    }
}
