<?php

namespace App\Http\Middleware;

use App\Models\User;
use Closure;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Symfony\Component\HttpFoundation\Response;

class ResolveApiUser
{
    /**
     * Authenticate via Bearer Sanctum token when present, or allow dev role
     * switching (?role=petugas|pemilik or X-Dev-Role header) when enabled.
     */
    public function handle(Request $request, Closure $next, ?string $requiredRole = null): Response
    {
        $bearerToken = $request->bearerToken();

        if ($bearerToken !== null && $bearerToken !== '') {
            $guard = Auth::guard('sanctum');
            if (method_exists($guard, 'forgetUser')) {
                $guard->forgetUser();
            }
            if (method_exists($guard, 'setRequest')) {
                $guard->setRequest($request);
            }
            $user = $guard->user();

            if (! $user instanceof User) {
                return response()->json([
                    'status' => 'error',
                    'message' => 'Token akses tidak valid atau sudah kedaluwarsa.',
                ], Response::HTTP_UNAUTHORIZED);
            }

            $request->setUserResolver(static fn () => $user);

            return $this->authorizeRole($user, $requiredRole, $next, $request);
        }

        if (config('tembakau.api_require_auth', false) || ! config('tembakau.dev_role_switch', true)) {
            return response()->json([
                'status' => 'error',
                'message' => 'Autentikasi diperlukan. Silakan login terlebih dahulu.',
            ], Response::HTTP_UNAUTHORIZED);
        }

        $requestedRole = $request->query('role') ?? $request->header('X-Dev-Role');
        if ($requestedRole !== null && ! in_array($requestedRole, ['admin', 'petugas', 'pemilik'], true)) {
            return response()->json([
                'status' => 'error',
                'message' => 'Parameter role tidak valid. Gunakan "admin", "petugas", atau "pemilik".',
            ], Response::HTTP_BAD_REQUEST);
        }

        $roleToResolve = $requestedRole ?? $requiredRole ?? 'pemilik';
        $user = User::where('role', $roleToResolve)->first() ?? User::first();

        if (! $user instanceof User) {
            return response()->json([
                'status' => 'error',
                'message' => 'Pengguna tidak ditemukan di basis data.',
            ], Response::HTTP_UNAUTHORIZED);
        }

        $request->setUserResolver(static fn () => $user);

        return $this->authorizeRole($user, $requiredRole, $next, $request);
    }

    private function authorizeRole(User $user, ?string $requiredRole, Closure $next, Request $request): Response
    {
        if (! $user->is_active) {
            return response()->json([
                'status' => 'error',
                'message' => 'Akun Anda sedang dinonaktifkan oleh Admin.',
            ], Response::HTTP_FORBIDDEN);
        }

        if ($requiredRole !== null && $user->role !== $requiredRole) {
            return response()->json([
                'status' => 'error',
                'message' => "Akses ditolak. Endpoint ini khusus untuk peran {$requiredRole}.",
            ], Response::HTTP_FORBIDDEN);
        }

        return $next($request);
    }
}
