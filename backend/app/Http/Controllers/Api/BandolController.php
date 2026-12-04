<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\StoreBandolRequest;
use App\Models\MitraBandol;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class BandolController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $query = trim((string) $request->query('q', ''));

        $bandols = MitraBandol::query()
            ->when($query !== '', function ($builder) use ($query): void {
                $builder->where(function ($sub) use ($query): void {
                    $sub->where('nama_bandol', 'like', "%{$query}%")
                        ->orWhere('barcode_id', 'like', "%{$query}%")
                        ->orWhere('asal_daerah', 'like', "%{$query}%");
                });
            })
            ->orderBy('nama_bandol')
            ->get()
            ->map(static fn (MitraBandol $bandol): array => [
                'id' => $bandol->id,
                'barcode_id' => $bandol->barcode_id,
                'nama_bandol' => $bandol->nama_bandol,
                'no_hp' => $bandol->no_hp,
                'asal_daerah' => $bandol->asal_daerah,
                'label' => sprintf('%s (%s)', $bandol->nama_bandol, $bandol->barcode_id),
            ]);

        return response()->json([
            'status' => 'success',
            'data' => $bandols,
        ]);
    }

    public function scan(string $barcodeId): JsonResponse
    {
        $normalized = strtoupper(trim($barcodeId));

        $bandol = MitraBandol::query()
            ->whereRaw('UPPER(barcode_id) = ?', [$normalized])
            ->first();

        if (! $bandol instanceof MitraBandol) {
            return response()->json([
                'status' => 'error',
                'message' => "Mitra bandol dengan barcode {$barcodeId} tidak ditemukan.",
            ], Response::HTTP_NOT_FOUND);
        }

        return response()->json([
            'status' => 'success',
            'data' => [
                'id' => $bandol->id,
                'barcode_id' => $bandol->barcode_id,
                'nama_bandol' => $bandol->nama_bandol,
                'no_hp' => $bandol->no_hp,
                'asal_daerah' => $bandol->asal_daerah,
            ],
        ]);
    }

    public function store(StoreBandolRequest $request): JsonResponse
    {
        $validated = $request->validated();
        $barcodeId = isset($validated['barcode_id']) && trim((string) $validated['barcode_id']) !== ''
            ? strtoupper(trim((string) $validated['barcode_id']))
            : $this->generateUniqueBarcodeId();

        $bandol = MitraBandol::create([
            'barcode_id' => $barcodeId,
            'nama_bandol' => trim((string) $validated['nama_bandol']),
            'no_hp' => $validated['no_hp'] ?? null,
            'asal_daerah' => $validated['asal_daerah'] ?? null,
        ]);

        return response()->json([
            'status' => 'success',
            'message' => 'Mitra bandol baru berhasil ditambahkan.',
            'data' => [
                'id' => $bandol->id,
                'barcode_id' => $bandol->barcode_id,
                'nama_bandol' => $bandol->nama_bandol,
                'no_hp' => $bandol->no_hp,
                'asal_daerah' => $bandol->asal_daerah,
            ],
        ], Response::HTTP_CREATED);
    }

    private function generateUniqueBarcodeId(): string
    {
        $nextSeq = (int) (MitraBandol::max('id') ?? 0) + 824;

        do {
            $candidate = sprintf('BND-%04d', $nextSeq);
            $exists = MitraBandol::where('barcode_id', $candidate)->exists();
            $nextSeq++;
        } while ($exists);

        return $candidate;
    }
}
