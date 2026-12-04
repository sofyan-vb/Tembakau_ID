<?php

namespace Tests\Feature;

use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AuthAndRoleTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(DatabaseSeeder::class);
    }

    public function test_login_dan_logout_dengan_token_sanctum(): void
    {
        $loginRes = $this->postJson('/api/auth/login', [
            'username' => 'samsul',
            'password' => 'password123',
        ]);

        $loginRes->assertOk()
            ->assertJsonPath('status', 'success')
            ->assertJsonPath('data.token_type', 'Bearer')
            ->assertJsonPath('data.user.nama', 'Bapak Samsul')
            ->assertJsonPath('data.user.role', 'pemilik');

        $token = $loginRes->json('data.token');
        $this->assertNotEmpty($token);

        $meRes = $this->withToken($token)->getJson('/api/auth/me');
        $meRes->assertOk()
            ->assertJsonPath('data.username', 'samsul');

        $logoutRes = $this->withToken($token)->postJson('/api/auth/logout');
        $logoutRes->assertOk()
            ->assertJsonPath('status', 'success');

        // Clear cached auth guard state before testing revoked token
        $this->app['auth']->forgetGuards();

        $afterLogout = $this->withToken($token)->getJson('/api/auth/me');
        $afterLogout->assertUnauthorized();
    }

    public function test_login_gagal_mengembalikan_401(): void
    {
        $res = $this->postJson('/api/auth/login', [
            'username' => 'samsul',
            'password' => 'salah123',
        ]);

        $res->assertUnauthorized()
            ->assertJsonPath('status', 'error');
    }

    public function test_pengalihan_peran_pengembangan_dan_pemisahan_akses(): void
    {
        // Rule 6: role switch query ?role=petugas
        $this->getJson('/api/beranda?role=petugas')
            ->assertOk()
            ->assertJsonPath('data.user.nama', 'Petugas Sortir')
            ->assertJsonPath('data.user.role', 'petugas');

        // Role switch query ?role=pemilik
        $this->getJson('/api/beranda?role=pemilik')
            ->assertOk()
            ->assertJsonPath('data.user.nama', 'Bapak Samsul')
            ->assertJsonPath('data.user.role', 'pemilik');

        // Petugas tidak boleh akses endpoint khusus pemilik
        $petugasToken = $this->postJson('/api/auth/login', [
            'username' => 'petugas',
            'password' => 'password123',
        ])->json('data.token');

        $this->withToken($petugasToken)
            ->getJson('/api/profil-saas')
            ->assertForbidden();

        $this->withToken($petugasToken)
            ->getJson('/api/bi/hpp-tren')
            ->assertForbidden();

        // Pemilik boleh akses
        $pemilikToken = $this->postJson('/api/auth/login', [
            'username' => 'samsul',
            'password' => 'password123',
        ])->json('data.token');

        $this->withToken($pemilikToken)
            ->getJson('/api/profil-saas')
            ->assertOk();
    }

    public function test_mode_strict_auth_menolak_request_tanpa_token(): void
    {
        config(['tembakau.api_require_auth' => true]);

        $this->getJson('/api/beranda')
            ->assertUnauthorized();
    }
}
