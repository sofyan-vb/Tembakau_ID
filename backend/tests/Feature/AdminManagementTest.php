<?php

namespace Tests\Feature;

use App\Models\User;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AdminManagementTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(DatabaseSeeder::class);
    }

    public function test_non_admin_ditolak_mengakses_endpoint_admin(): void
    {
        $pemilikToken = $this->postJson('/api/auth/login', [
            'username' => 'samsul',
            'password' => 'password123',
        ])->json('data.token');

        $this->withToken($pemilikToken)
            ->getJson('/api/admin/overview')
            ->assertForbidden();

        $this->withToken($pemilikToken)
            ->getJson('/api/admin/users')
            ->assertForbidden();

        $this->withToken($pemilikToken)
            ->postJson('/api/auth/profile-photo', ['foto_profil' => 'data:image/png;base64,AA=='])
            ->assertForbidden();

        $petugasToken = $this->postJson('/api/auth/login', [
            'username' => 'petugas',
            'password' => 'password123',
        ])->json('data.token');

        $this->withToken($petugasToken)
            ->postJson('/api/auth/profile-photo', ['foto_profil' => 'data:image/png;base64,AA=='])
            ->assertForbidden();
    }

    public function test_admin_dapat_kelola_akses_pengguna_dan_saas(): void
    {
        $adminLogin = $this->postJson('/api/auth/login', [
            'username' => 'admin',
            'password' => 'password123',
        ]);
        $adminLogin->assertOk()
            ->assertJsonPath('data.user.role', 'admin');

        $adminToken = $adminLogin->json('data.token');

        // Cek overview dan daftar users
        $this->withToken($adminToken)
            ->getJson('/api/admin/overview')
            ->assertOk()
            ->assertJsonPath('data.ringkasan_sistem.jumlah_admin', 1)
            ->assertJsonPath('data.ringkasan_sistem.jumlah_pemilik', 1)
            ->assertJsonPath('data.ringkasan_sistem.jumlah_petugas', 1);

        // Tambah pengguna baru
        $createRes = $this->withToken($adminToken)->postJson('/api/admin/users', [
            'nama' => 'Petugas Malam',
            'username' => 'petugas2',
            'password' => 'rahasia123',
            'role' => 'petugas',
            'shift' => 'Shift Malam',
        ]);
        $createRes->assertCreated()
            ->assertJsonPath('data.username', 'petugas2')
            ->assertJsonPath('data.is_active', true);

        $newUserId = (int) $createRes->json('data.id');

        // Ubah role petugas2 menjadi pemilik dan nonaktifkan
        $this->withToken($adminToken)
            ->putJson("/api/admin/users/{$newUserId}", [
                'role' => 'pemilik',
                'is_active' => false,
            ])
            ->assertOk()
            ->assertJsonPath('data.role', 'pemilik')
            ->assertJsonPath('data.is_active', false);

        // User nonaktif ditolak saat login
        $this->postJson('/api/auth/login', [
            'username' => 'petugas2',
            'password' => 'rahasia123',
        ])->assertForbidden();

        // Update pengaturan SaaS oleh Admin
        $this->withToken($adminToken)
            ->putJson('/api/admin/saas', [
                'nama_gudang' => 'Gudang Tembakau Bapak Samsul',
                'nama_paket' => 'Enterprise Plus',
                'status_aktif' => false,
                'kuota_baris_maks' => 25000,
                'berlaku_hingga' => '2028-12-31',
            ])
            ->assertOk()
            ->assertJsonPath('data.nama_paket', 'Enterprise Plus')
            ->assertJsonPath('data.status_aktif', false)
            ->assertJsonPath('data.kuota_baris_maks', 25000);

        // Admin dan pengguna dapat mengubah foto_profil
        $sampleB64 = 'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';
        $this->withToken($adminToken)
            ->postJson('/api/auth/profile-photo', ['foto_profil' => $sampleB64])
            ->assertOk()
            ->assertJsonPath('data.foto_profil', $sampleB64);

        $this->withToken($adminToken)
            ->putJson("/api/admin/users/{$newUserId}", ['foto_profil' => $sampleB64])
            ->assertOk()
            ->assertJsonPath('data.foto_profil', $sampleB64);

        // Hapus user baru yang belum punya transaksi
        $this->withToken($adminToken)
            ->deleteJson("/api/admin/users/{$newUserId}")
            ->assertOk();

        $this->assertDatabaseMissing('users', ['id' => $newUserId]);
    }
}
