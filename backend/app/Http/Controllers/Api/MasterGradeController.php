<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\MasterGrade;
use Illuminate\Http\JsonResponse;

class MasterGradeController extends Controller
{
    public function index(): JsonResponse
    {
        $grades = MasterGrade::query()
            ->orderBy('kode_tali')
            ->get()
            ->map(static fn (MasterGrade $grade): array => [
                'id' => $grade->id,
                'kode_tali' => $grade->kode_tali,
                'nama_grade' => $grade->nama_grade,
                'harga_per_kg' => (int) $grade->harga_per_kg,
                'keterangan' => $grade->keterangan,
            ]);

        return response()->json([
            'status' => 'success',
            'data' => $grades,
        ]);
    }
}
