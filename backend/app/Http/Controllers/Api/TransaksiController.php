<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\StoreTransaksiRequest;
use App\Models\User;
use App\Services\TransaksiService;
use Illuminate\Http\JsonResponse;
use InvalidArgumentException;
use Symfony\Component\HttpFoundation\Response;

class TransaksiController extends Controller
{
    public function __construct(
        private readonly TransaksiService $transaksiService
    ) {}

    public function store(StoreTransaksiRequest $request): JsonResponse
    {
        /** @var User $petugas */
        $petugas = $request->user();
        $validated = $request->validated();

        try {
            $result = $this->transaksiService->simpanTransaksi(
                (int) $validated['id_bandol'],
                $validated['items'],
                $petugas
            );
        } catch (InvalidArgumentException $e) {
            return response()->json([
                'status' => 'error',
                'message' => $e->getMessage(),
            ], Response::HTTP_BAD_REQUEST);
        }

        return response()->json([
            'status' => 'success',
            'message' => 'Transaksi berhasil disimpan dengan potongan otomatis -2 kg per karung.',
            'data' => $result,
        ], Response::HTTP_CREATED);
    }

    public function nota(int $id): JsonResponse
    {
        $nota = $this->transaksiService->getNotaTransaksi($id);

        if ($nota === null) {
            return response()->json([
                'status' => 'error',
                'message' => 'Transaksi tidak ditemukan.',
            ], Response::HTTP_NOT_FOUND);
        }

        return response()->json([
            'status' => 'success',
            'data' => $nota,
        ]);
    }

    public function destroy(int $id): JsonResponse
    {
        $deleted = $this->transaksiService->hapusTransaksi($id);

        if (! $deleted) {
            return response()->json([
                'status' => 'error',
                'message' => 'Transaksi tidak ditemukan.',
            ], Response::HTTP_NOT_FOUND);
        }

        return response()->json([
            'status' => 'success',
            'message' => 'Transaksi berhasil dihapus dan grafik diperbarui.',
        ]);
    }
}
