<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use App\Services\BiAnalyticsService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ProfilSaasController extends Controller
{
    public function __construct(
        private readonly BiAnalyticsService $biAnalyticsService
    ) {}

    public function show(Request $request): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        return response()->json([
            'status' => 'success',
            'data' => $this->biAnalyticsService->getProfilSaas($user),
        ]);
    }
}
