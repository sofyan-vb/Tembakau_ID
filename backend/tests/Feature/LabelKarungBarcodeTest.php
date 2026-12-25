<?php

namespace Tests\Feature;

use App\Models\LabelKarung;
use App\Models\MitraBandol;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class LabelKarungBarcodeTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(DatabaseSeeder::class);
    }

    public function test_non_admin_ditolak_mengelola_label_barcode(): void
    {
        $petugasToken = $this->postJson('/api/auth/login', [
            'username' => 'petugas',
            'password' => 'password123',
        ])->json('data.token');

        $this->withToken($petugasToken)
            ->getJson('/api/admin/labels')
            ->assertForbidden();

        $this->withToken($petugasToken)
            ->postJson('/api/admin/labels', [
                'id_bandol' => 1,
                'kode_tali' => 'TL-A01',
                'berat_kotor_kg' => 52,
            ])
            ->assertForbidden();
    }

    public function test_admin_buat_barcode_scan_petugas_kunci_terpakai_dan_reset_jika_dihapus(): void
    {
        $adminToken = $this->postJson('/api/auth/login', [
            'username' => 'admin',
            'password' => 'password123',
        ])->json('data.token');

        $petugasToken = $this->postJson('/api/auth/login', [
            'username' => 'petugas',
            'password' => 'password123',
        ])->json('data.token');

        $bandol = MitraBandol::create([
            'barcode_id' => 'BND-0824',
            'nama_bandol' => 'Mas Beni',
            'no_hp' => '081234567890',
            'asal_daerah' => 'Temanggung',
        ]);

        // Validasi berat kotor <= 2 kg ditolak HTTP 400
        $this->withToken($adminToken)
            ->postJson('/api/admin/labels', [
                'id_bandol' => $bandol->id,
                'kode_tali' => 'TL-A01',
                'berat_kotor_kg' => 2.0,
            ])
            ->assertStatus(400);

        // Admin cetak barcode karung tanpa input berat terlebih dahulu
        $createRes = $this->withToken($adminToken)
            ->postJson('/api/admin/labels', [
                'id_bandol' => $bandol->id,
                'kode_tali' => 'TL-A01',
                'c1_warna' => 5,
                'c2_kekeringan' => 4,
                'c3_aroma' => 5,
                'c4_kerapian' => 4,
                'catatan' => 'Lolos Seleksi Pagi',
            ]);

        $createRes->assertCreated()
            ->assertJsonPath('status', 'success')
            ->assertJsonPath('data.status', 'TERSEDIA')
            ->assertJsonPath('data.kode_tali', 'TL-A01')
            ->assertJsonPath('data.harga_per_kg', 70000)
            ->assertJsonPath('data.berat_kotor_kg', null)
            ->assertJsonPath('data.berat_bersih_kg', null)
            ->assertJsonPath('data.subtotal', null);

        $kodeLabel = (string) $createRes->json('data.kode_label');
        $labelId = (int) $createRes->json('data.id');
        $this->assertStringStartsWith('KRN-', $kodeLabel);

        // Petugas scan barcode karung: muncul nama bandol, grade, mutu, namun berat masih null
        $this->withToken($petugasToken)
            ->getJson('/api/label-karung/scan/'.strtolower($kodeLabel))
            ->assertOk()
            ->assertJsonPath('data.id', $labelId)
            ->assertJsonPath('data.bandol.nama_bandol', 'Mas Beni')
            ->assertJsonPath('data.berat_kotor_kg', null)
            ->assertJsonPath('data.penilaian_mutu.c1_warna', 5);

        // Petugas timbang karung lalu input berat 58.5 kg; percobaan mengubah kode_tali/harga harus diabaikan server
        $txRes = $this->withToken($petugasToken)
            ->postJson('/api/transaksi', [
                'id_bandol' => $bandol->id,
                'items' => [
                    [
                        'id_label_karung' => $labelId,
                        'kode_tali' => 'TL-C03',
                        'harga_per_kg' => 12345,
                        'berat_kotor_kg' => 58.5,
                        'penilaian_mutu' => [
                            'c1_warna' => 1,
                            'c2_kekeringan' => 1,
                            'c3_aroma' => 1,
                            'c4_kerapian' => 1,
                        ],
                    ],
                ],
            ]);

        $txRes->assertCreated()
            ->assertJsonPath('data.total_harga', 3955000);
        $idTransaksi = (int) $txRes->json('data.id_transaksi');

        $savedLabel = LabelKarung::findOrFail($labelId);
        $this->assertSame(LabelKarung::STATUS_TERPAKAI, $savedLabel->status);
        $this->assertSame('TL-A01', $savedLabel->kode_tali);
        $this->assertSame(70000, $savedLabel->harga_per_kg);
        $this->assertEquals(58.5, $savedLabel->berat_kotor_kg);
        $this->assertEquals(56.5, $savedLabel->berat_bersih_kg);
        $this->assertSame(3955000, $savedLabel->subtotal);

        // Scan ulang label yang sudah terpakai ditolak HTTP 409 Conflict
        $this->withToken($petugasToken)
            ->getJson("/api/label-karung/scan/{$kodeLabel}")
            ->assertStatus(409);

        // Kirim ulang transaksi dengan label yang sama ditolak HTTP 400
        $this->withToken($petugasToken)
            ->postJson('/api/transaksi', [
                'id_bandol' => $bandol->id,
                'items' => [
                    [
                        'id_label_karung' => $labelId,
                        'kode_tali' => 'TL-A01',
                        'harga_per_kg' => 70000,
                        'berat_kotor_kg' => 58.5,
                    ],
                ],
            ])
            ->assertStatus(400);

        // Admin tidak boleh hapus label TERPAKAI
        $this->withToken($adminToken)
            ->deleteJson("/api/admin/labels/{$labelId}")
            ->assertStatus(409);

        // Jika transaksi dihapus, label otomatis kembali TERSEDIA dan berat kembali null
        $this->withToken($petugasToken)
            ->deleteJson("/api/transaksi/{$idTransaksi}")
            ->assertOk();

        $resetLabel = LabelKarung::findOrFail($labelId);
        $this->assertSame(LabelKarung::STATUS_TERSEDIA, $resetLabel->status);
        $this->assertNull($resetLabel->berat_kotor_kg);
        $this->assertNull($resetLabel->berat_bersih_kg);
        $this->assertNull($resetLabel->subtotal);

        // Setelah kembali TERSEDIA, Admin bisa menghapus label jika tidak dipakai
        $this->withToken($adminToken)
            ->deleteJson("/api/admin/labels/{$labelId}")
            ->assertOk();
    }
}
