<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Services\BiAnalyticsService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;
use Symfony\Component\HttpFoundation\Response;

class RekapController extends Controller
{
    public function __construct(
        private readonly BiAnalyticsService $biAnalyticsService
    ) {}

    public function rekapHarian(Request $request): JsonResponse
    {
        $validator = Validator::make($request->query(), [
            'tanggal' => ['nullable', 'date_format:Y-m-d'],
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'message' => 'Format parameter tanggal harus YYYY-MM-DD.',
                'errors' => $validator->errors(),
            ], Response::HTTP_BAD_REQUEST);
        }

        $result = $this->biAnalyticsService->getRekapHarian($request->query('tanggal'));

        return response()->json([
            'status' => 'success',
            'tanggal' => $result['tanggal'],
            'data' => $result['data'],
        ]);
    }

    public function hppTren(Request $request): JsonResponse
    {
        $validator = Validator::make($request->query(), [
            'tanggal_mulai' => ['nullable', 'date_format:Y-m-d'],
            'tanggal_selesai' => ['nullable', 'date_format:Y-m-d'],
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'message' => 'Format tanggal_mulai/tanggal_selesai harus YYYY-MM-DD.',
                'errors' => $validator->errors(),
            ], Response::HTTP_BAD_REQUEST);
        }

        $result = $this->biAnalyticsService->getHppTren(
            $request->query('tanggal_mulai'),
            $request->query('tanggal_selesai')
        );

        return response()->json([
            'status' => 'success',
            'data' => $result,
        ]);
    }
}
