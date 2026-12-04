<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\LanggananSaas;
use App\Models\MasterGrade;
use App\Models\MitraBandol;
use App\Models\Transaksi;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Validator;
use Illuminate\Validation\Rule;
use Symfony\Component\HttpFoundation\Response;

class AdminController extends Controller
{
    public function overview(): JsonResponse
    {
        $totalUsers = User::count();
        $activeUsers = User::where('is_active', true)->count();
        $adminCount = User::where('role', 'admin')->count();
        $pemilikCount = User::where('role', 'pemilik')->count();
        $petugasCount = User::where('role', 'petugas')->count();

        $langganan = LanggananSaas::first();
        $totalBarisTransaksi = DB::table('transaksi')->count() + DB::table('transaksi_detail')->count();
        $kuotaMaks = (int) ($langganan?->kuota_baris_maks ?? 10000);
        $persentase = $kuotaMaks > 0
            ? min(100.0, round(($totalBarisTransaksi / $kuotaMaks) * 100, 2))
            : 0.0;

        return response()->json([
            'status' => 'success',
            'data' => [
                'ringkasan_sistem' => [
                    'total_pengguna' => $totalUsers,
                    'pengguna_aktif' => $activeUsers,
                    'jumlah_admin' => $adminCount,
                    'jumlah_pemilik' => $pemilikCount,
                    'jumlah_petugas' => $petugasCount,
                    'total_transaksi' => Transaksi::count(),
                    'total_bandol' => MitraBandol::count(),
                ],
                'layanan_saas' => [
                    'id' => $langganan?->id,
                    'nama_gudang' => $langganan?->nama_gudang ?? 'Gudang TembakauID',
                    'nama_paket' => $langganan?->nama_paket ?? 'Premium Enterprise',
                    'status_aktif' => (bool) ($langganan?->status_aktif ?? true),
                    'berlaku_hingga' => $langganan?->berlaku_hingga?->toDateString(),
                    'total_baris_tersimpan' => $totalBarisTransaksi,
                    'kuota_baris_maks' => $kuotaMaks,
                    'persentase_kuota' => $persentase,
                ],
            ],
        ]);
    }

    public function users(): JsonResponse
    {
        $users = User::query()
            ->withCount('transaksi')
            ->orderByRaw("CASE role WHEN 'admin' THEN 1 WHEN 'pemilik' THEN 2 ELSE 3 END")
            ->orderBy('id')
            ->get()
            ->map(static fn (User $u): array => [
                'id' => $u->id,
                'nama' => $u->nama,
                'username' => $u->username,
                'role' => $u->role,
                'shift' => $u->shift,
                'is_active' => (bool) $u->is_active,
                'foto_profil' => $u->foto_profil,
                'transaksi_count' => (int) $u->transaksi_count,
                'created_at' => $u->created_at?->toIso8601String(),
            ]);

        return response()->json([
            'status' => 'success',
            'data' => $users,
        ]);
    }

    public function storeUser(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'nama' => ['required', 'string', 'max:100'],
            'username' => ['required', 'string', 'max:50', 'alpha_dash', 'unique:users,username'],
            'password' => ['required', 'string', 'min:6', 'max:100'],
            'role' => ['required', Rule::in(['admin', 'pemilik', 'petugas'])],
            'shift' => ['nullable', 'string', 'max:30'],
            'is_active' => ['nullable', 'boolean'],
            'foto_profil' => ['nullable', 'string', 'max:1000000'],
        ], [
            'username.unique' => 'Username sudah terdaftar.',
            'username.alpha_dash' => 'Username hanya boleh huruf, angka, garis bawah, atau tanda hubung.',
            'password.min' => 'Password minimal 6 karakter.',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'message' => $validator->errors()->first(),
                'errors' => $validator->errors(),
            ], Response::HTTP_BAD_REQUEST);
        }

        $validated = $validator->validated();
        $user = User::create([
            'nama' => trim((string) $validated['nama']),
            'username' => trim((string) $validated['username']),
            'password_hash' => Hash::make((string) $validated['password']),
            'role' => $validated['role'],
            'shift' => trim((string) ($validated['shift'] ?? 'Shift Pagi')),
            'is_active' => array_key_exists('is_active', $validated) ? (bool) $validated['is_active'] : true,
            'foto_profil' => isset($validated['foto_profil']) && trim((string) $validated['foto_profil']) !== ''
                ? trim((string) $validated['foto_profil'])
                : null,
        ]);

        return response()->json([
            'status' => 'success',
            'message' => 'Pengguna baru berhasil ditambahkan.',
            'data' => [
                'id' => $user->id,
                'nama' => $user->nama,
                'username' => $user->username,
                'role' => $user->role,
                'shift' => $user->shift,
                'is_active' => (bool) $user->is_active,
                'foto_profil' => $user->foto_profil,
                'transaksi_count' => 0,
            ],
        ], Response::HTTP_CREATED);
    }

    public function updateUser(Request $request, int $id): JsonResponse
    {
        $target = User::find($id);
        if (! $target instanceof User) {
            return response()->json([
                'status' => 'error',
                'message' => 'Pengguna tidak ditemukan.',
            ], Response::HTTP_NOT_FOUND);
        }

        $validator = Validator::make($request->all(), [
            'nama' => ['sometimes', 'required', 'string', 'max:100'],
            'role' => ['sometimes', 'required', Rule::in(['admin', 'pemilik', 'petugas'])],
            'shift' => ['sometimes', 'nullable', 'string', 'max:30'],
            'is_active' => ['sometimes', 'boolean'],
            'password' => ['nullable', 'string', 'min:6', 'max:100'],
            'foto_profil' => ['sometimes', 'nullable', 'string', 'max:1000000'],
        ], [
            'password.min' => 'Password baru minimal 6 karakter.',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'message' => $validator->errors()->first(),
                'errors' => $validator->errors(),
            ], Response::HTTP_BAD_REQUEST);
        }

        $validated = $validator->validated();
        /** @var User $actor */
        $actor = $request->user();

        if ($actor->id === $target->id) {
            if (array_key_exists('is_active', $validated) && ! (bool) $validated['is_active']) {
                return response()->json([
                    'status' => 'error',
                    'message' => 'Admin tidak dapat menonaktifkan akunnya sendiri.',
                ], Response::HTTP_BAD_REQUEST);
            }
            if (isset($validated['role']) && $validated['role'] !== 'admin') {
                return response()->json([
                    'status' => 'error',
                    'message' => 'Admin tidak dapat menurunkan peran akunnya sendiri.',
                ], Response::HTTP_BAD_REQUEST);
            }
        }

        $roleChanged = isset($validated['role']) && $validated['role'] !== $target->role;
        $deactivated = array_key_exists('is_active', $validated) && ! (bool) $validated['is_active'];

        if (isset($validated['nama'])) {
            $target->nama = trim((string) $validated['nama']);
        }
        if (isset($validated['role'])) {
            $target->role = $validated['role'];
        }
        if (array_key_exists('shift', $validated)) {
            $target->shift = trim((string) ($validated['shift'] ?? 'Shift Pagi'));
        }
        if (array_key_exists('is_active', $validated)) {
            $target->is_active = (bool) $validated['is_active'];
        }
        if (! empty($validated['password'])) {
            $target->password_hash = Hash::make((string) $validated['password']);
        }
        if (array_key_exists('foto_profil', $validated)) {
            $foto = $validated['foto_profil'];
            $target->foto_profil = is_string($foto) && trim($foto) !== '' ? trim($foto) : null;
        }

        $target->save();

        if ($roleChanged || $deactivated || ! empty($validated['password'])) {
            $target->tokens()->delete();
        }

        return response()->json([
            'status' => 'success',
            'message' => 'Hak akses dan data pengguna berhasil diperbarui.',
            'data' => [
                'id' => $target->id,
                'nama' => $target->nama,
                'username' => $target->username,
                'role' => $target->role,
                'shift' => $target->shift,
                'is_active' => (bool) $target->is_active,
                'foto_profil' => $target->foto_profil,
                'transaksi_count' => $target->transaksi()->count(),
            ],
        ]);
    }

    public function destroyUser(Request $request, int $id): JsonResponse
    {
        $target = User::find($id);
        if (! $target instanceof User) {
            return response()->json([
                'status' => 'error',
                'message' => 'Pengguna tidak ditemukan.',
            ], Response::HTTP_NOT_FOUND);
        }

        /** @var User $actor */
        $actor = $request->user();
        if ($actor->id === $target->id) {
            return response()->json([
                'status' => 'error',
                'message' => 'Tidak dapat menghapus akun Anda sendiri.',
            ], Response::HTTP_BAD_REQUEST);
        }

        if ($target->transaksi()->exists()) {
            return response()->json([
                'status' => 'error',
                'message' => 'Pengguna sudah memiliki histori transaksi. Silakan nonaktifkan aksesnya saja.',
            ], Response::HTTP_BAD_REQUEST);
        }

        $target->tokens()->delete();
        $target->delete();

        return response()->json([
            'status' => 'success',
            'message' => 'Pengguna berhasil dihapus.',
        ]);
    }

    public function updateSaas(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'nama_gudang' => ['required', 'string', 'max:100'],
            'nama_paket' => ['required', 'string', 'max:100'],
            'status_aktif' => ['required', 'boolean'],
            'kuota_baris_maks' => ['required', 'integer', 'min:100', 'max:10000000'],
            'berlaku_hingga' => ['required', 'date_format:Y-m-d'],
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'message' => $validator->errors()->first(),
                'errors' => $validator->errors(),
            ], Response::HTTP_BAD_REQUEST);
        }

        $validated = $validator->validated();
        $langganan = LanggananSaas::first();
        if (! $langganan instanceof LanggananSaas) {
            $langganan = LanggananSaas::create($validated);
        } else {
            $langganan->update($validated);
        }

        return response()->json([
            'status' => 'success',
            'message' => 'Pengaturan akses SaaS gudang berhasil diperbarui.',
            'data' => [
                'id' => $langganan->id,
                'nama_gudang' => $langganan->nama_gudang,
                'nama_paket' => $langganan->nama_paket,
                'status_aktif' => (bool) $langganan->status_aktif,
                'kuota_baris_maks' => (int) $langganan->kuota_baris_maks,
                'berlaku_hingga' => $langganan->berlaku_hingga?->toDateString(),
            ],
        ]);
    }

    public function updateMasterGrade(Request $request, int $id): JsonResponse
    {
        $grade = MasterGrade::find($id);
        if (! $grade instanceof MasterGrade) {
            return response()->json([
                'status' => 'error',
                'message' => 'Master grade tidak ditemukan.',
            ], Response::HTTP_NOT_FOUND);
        }

        $validator = Validator::make($request->all(), [
            'nama_grade' => ['required', 'string', 'max:50'],
            'harga_per_kg' => ['required', 'integer', 'min:1000'],
            'keterangan' => ['nullable', 'string', 'max:255'],
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'message' => $validator->errors()->first(),
                'errors' => $validator->errors(),
            ], Response::HTTP_BAD_REQUEST);
        }

        $grade->update($validator->validated());

        return response()->json([
            'status' => 'success',
            'message' => 'Harga master grade berhasil diperbarui.',
            'data' => [
                'id' => $grade->id,
                'kode_tali' => $grade->kode_tali,
                'nama_grade' => $grade->nama_grade,
                'harga_per_kg' => (int) $grade->harga_per_kg,
                'keterangan' => $grade->keterangan,
            ],
        ]);
    }
}
