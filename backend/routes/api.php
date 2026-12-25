<?php

use App\Http\Controllers\Api\AdminController;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\BandolController;
use App\Http\Controllers\Api\BerandaController;
use App\Http\Controllers\Api\IntelligenceController;
use App\Http\Controllers\Api\LabelKarungController;
use App\Http\Controllers\Api\MasterGradeController;
use App\Http\Controllers\Api\ProfilSaasController;
use App\Http\Controllers\Api\RekapController;
use App\Http\Controllers\Api\TransaksiController;
use App\Http\Middleware\ResolveApiUser;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\Route;

Route::get('/', static fn (): JsonResponse => response()->json([
    'status' => 'success',
    'service' => 'TembakauID Backend REST API',
    'timezone' => config('app.timezone'),
    'server_time' => now('Asia/Jakarta')->toIso8601String(),
    'endpoints' => [
        'GET /api/beranda',
        'GET /api/bandol',
        'GET /api/bandol/scan/{barcode_id}',
        'POST /api/bandol',
        'GET /api/master-grade',
        'POST /api/transaksi',
        'GET /api/transaksi/{id}/nota',
        'GET /api/rekap-harian',
        'GET /api/bi/hpp-tren',
        'GET /api/profil-saas',
        'POST /api/auth/login',
        'POST /api/auth/logout',
        'GET /api/auth/me',
        'POST /api/auth/profile-photo',
        'POST /api/ba/prediksi-mutu',
        'POST /api/spk/hitung-grade',
        'GET /api/dataset/export',
    ],
]));

/*
|--------------------------------------------------------------------------
| Autentikasi & Sesi Pengguna
|--------------------------------------------------------------------------
*/
Route::post('/auth/login', [AuthController::class, 'login']);
Route::post('/auth/logout', [AuthController::class, 'logout'])->middleware('auth:sanctum');
Route::get('/auth/me', [AuthController::class, 'me'])->middleware(ResolveApiUser::class);
Route::post('/auth/profile-photo', [AuthController::class, 'updateProfilePhoto'])->middleware(ResolveApiUser::class);

/*
|--------------------------------------------------------------------------
| Rute Operasional, BI, BA, & SPK (Mendukung Bearer Token & Dev ?role=)
|--------------------------------------------------------------------------
*/
Route::middleware([ResolveApiUser::class])->group(function (): void {
    // BI & Beranda
    Route::get('/beranda', [BerandaController::class, 'index']);
    Route::get('/rekap-harian', [RekapController::class, 'rekapHarian']);
    Route::get('/bi/hpp-tren', [RekapController::class, 'hppTren'])->middleware(ResolveApiUser::class.':pemilik');
    Route::get('/profil-saas', [ProfilSaasController::class, 'show'])->middleware(ResolveApiUser::class.':pemilik');

    // e-Business (Pos Timbang & Mitra Bandol)
    Route::get('/bandol', [BandolController::class, 'index']);
    Route::get('/bandol/scan/{barcode_id}', [BandolController::class, 'scan']);
    Route::post('/bandol', [BandolController::class, 'store']);
    Route::get('/label-karung/scan/{kode_label}', [LabelKarungController::class, 'scan']);
    Route::get('/master-grade', [MasterGradeController::class, 'index']);
    Route::post('/transaksi', [TransaksiController::class, 'store']);
    Route::get('/transaksi/{id}/nota', [TransaksiController::class, 'nota']);
    Route::delete('/transaksi/{id}', [TransaksiController::class, 'destroy']);

    // Business Analytics (BA) & SPK Fuzzy-AHP & Export Dataset
    Route::post('/ba/prediksi-mutu', [IntelligenceController::class, 'prediksiMutu']);
    Route::post('/spk/hitung-grade', [IntelligenceController::class, 'hitungGrade']);
    Route::get('/dataset/export', [IntelligenceController::class, 'exportDataset']);

    // Khusus Admin (Manajemen Hak Akses Pengguna, SaaS Gudang, & Master Grade)
    Route::middleware([ResolveApiUser::class.':admin'])->prefix('admin')->group(function (): void {
        Route::get('/overview', [AdminController::class, 'overview']);
        Route::get('/users', [AdminController::class, 'users']);
        Route::post('/users', [AdminController::class, 'storeUser']);
        Route::put('/users/{id}', [AdminController::class, 'updateUser']);
        Route::delete('/users/{id}', [AdminController::class, 'destroyUser']);
        Route::put('/saas', [AdminController::class, 'updateSaas']);
        Route::put('/master-grade/{id}', [AdminController::class, 'updateMasterGrade']);
        Route::get('/labels', [LabelKarungController::class, 'index']);
        Route::post('/labels', [LabelKarungController::class, 'store']);
        Route::delete('/labels/{id}', [LabelKarungController::class, 'destroy']);
    });
});
