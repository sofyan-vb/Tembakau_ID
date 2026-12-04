<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Validator;
use Symfony\Component\HttpFoundation\Response;

class AuthController extends Controller
{
    public function login(Request $request): JsonResponse
    {
        $credentials = $request->validate([
            'username' => ['required', 'string'],
            'password' => ['required', 'string'],
        ], [
            'username.required' => 'Username wajib diisi.',
            'password.required' => 'Password wajib diisi.',
        ]);

        $user = User::where('username', trim($credentials['username']))->first();

        if (! $user instanceof User || ! Hash::check($credentials['password'], $user->password_hash)) {
            return response()->json([
                'status' => 'error',
                'message' => 'Username atau password salah.',
            ], Response::HTTP_UNAUTHORIZED);
        }

        if (! $user->is_active) {
            return response()->json([
                'status' => 'error',
                'message' => 'Akun Anda sedang dinonaktifkan oleh Admin.',
            ], Response::HTTP_FORBIDDEN);
        }

        $token = $user->createToken('tembakauid-api-token')->plainTextToken;

        return response()->json([
            'status' => 'success',
            'message' => 'Login berhasil.',
            'data' => [
                'token' => $token,
                'token_type' => 'Bearer',
                'user' => [
                    'id' => $user->id,
                    'nama' => $user->nama,
                    'username' => $user->username,
                    'role' => $user->role,
                    'shift' => $user->shift,
                    'is_active' => (bool) $user->is_active,
                    'foto_profil' => $user->foto_profil,
                ],
            ],
        ]);
    }

    public function logout(Request $request): JsonResponse
    {
        /** @var User|null $user */
        $user = $request->user();

        if ($user instanceof User && $user->currentAccessToken() !== null) {
            $user->currentAccessToken()->delete();
        }

        return response()->json([
            'status' => 'success',
            'message' => 'Logout berhasil. Sesi token telah dihapus.',
        ]);
    }

    public function me(Request $request): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        return response()->json([
            'status' => 'success',
            'data' => [
                'id' => $user->id,
                'nama' => $user->nama,
                'username' => $user->username,
                'role' => $user->role,
                'shift' => $user->shift,
                'is_active' => (bool) $user->is_active,
                'foto_profil' => $user->foto_profil,
            ],
        ]);
    }

    public function updateProfilePhoto(Request $request): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        if ($user->role !== 'admin') {
            return response()->json([
                'status' => 'error',
                'message' => 'Hanya admin yang berwenang mengubah foto profil.',
            ], Response::HTTP_FORBIDDEN);
        }

        $validator = Validator::make($request->all(), [
            'foto_profil' => ['nullable', 'string', 'max:1000000'],
        ], [
            'foto_profil.max' => 'Ukuran foto profil terlalu besar. Pilih gambar yang lebih kecil.',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'message' => $validator->errors()->first(),
                'errors' => $validator->errors(),
            ], Response::HTTP_BAD_REQUEST);
        }

        $foto = $request->input('foto_profil');
        $user->foto_profil = is_string($foto) && trim($foto) !== '' ? trim($foto) : null;
        $user->save();

        return response()->json([
            'status' => 'success',
            'message' => $user->foto_profil !== null
                ? 'Foto profil berhasil diperbarui.'
                : 'Foto profil berhasil dihapus.',
            'data' => [
                'id' => $user->id,
                'nama' => $user->nama,
                'username' => $user->username,
                'role' => $user->role,
                'shift' => $user->shift,
                'is_active' => (bool) $user->is_active,
                'foto_profil' => $user->foto_profil,
            ],
        ]);
    }
}
