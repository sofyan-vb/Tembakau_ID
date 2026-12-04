<?php

namespace Tests\Feature;

use App\Models\User;
use Database\Seeders\DatabaseSeeder;
use Database\Seeders\DemoTransactionSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Tests\TestCase;

class BiAndIntelligenceTest extends TestCase
{
    use RefreshDatabase;

    public function test_beranda_saat_database_transaksi_kosong_tidak_mengembalikan_null(): void
    {
        User::create([
            'nama' => 'Bapak Samsul',
            'username' => 'samsul',
            'password_hash' => Hash::make('password123'),
            'role' => 'pemilik',
            'shift' => 'Shift Pagi',
        ]);

        $res = $this->getJson('/api/beranda');
        $res->assertOk()
            ->assertJsonPath('status', 'success')
            ->assertJsonPath('data.ringkasan_hari_ini.total_tonase_kg', 0)
            ->assertJsonPath('data.ringkasan_hari_ini.jumlah_bandol', 0)
            ->assertJsonPath('data.ringkasan_hari_ini.total_nilai_pembelian', 0)
            ->assertJsonPath('data.ringkasan_hari_ini.estimasi_hpp_per_kg', 0)
            ->assertJsonCount(7, 'data.grafik_7_hari');

        foreach ($res->json('data.grafik_7_hari') as $day) {
            $this->assertSame(0, $day['total_kg']);
        }
    }

    public function test_endpoint_bi_rekap_hpp_dan_profil_saas(): void
    {
        $this->seed(DemoTransactionSeeder::class);

        $beranda = $this->getJson('/api/beranda');
        $beranda->assertOk()
            ->assertJsonPath('data.ringkasan_hari_ini.jumlah_bandol', 2)
            ->assertJsonPath('data.ringkasan_hari_ini.total_tonase_kg', 420)
            ->assertJsonCount(7, 'data.grafik_7_hari');

        $rekap = $this->getJson('/api/rekap-harian');
        $rekap->assertOk()
            ->assertJsonPath('status', 'success')
            ->assertJsonCount(2, 'data');

        $this->getJson('/api/rekap-harian?tanggal=bukan-tanggal')
            ->assertStatus(400);

        $hpp = $this->getJson('/api/bi/hpp-tren?role=pemilik');
        $hpp->assertOk()
            ->assertJsonPath('status', 'success')
            ->assertJsonCount(3, 'data.distribusi_grade');

        $profil = $this->getJson('/api/profil-saas?role=pemilik');
        $profil->assertOk()
            ->assertJsonPath('data.layanan_saas.nama_paket', 'Premium Enterprise')
            ->assertJsonPath('data.layanan_saas.label_status', 'Premium Enterprise - AKTIF');
    }

    public function test_endpoint_ba_decision_tree_spk_fuzzy_ahp_dan_export_dataset(): void
    {
        $this->seed(DemoTransactionSeeder::class);

        $baRes = $this->postJson('/api/ba/prediksi-mutu', [
            'warna' => 'kuning keemasan',
            'kekeringan' => 'kering merata',
            'ketebalan' => 'sedang',
            'aroma' => 'harum tajam',
        ]);

        $baRes->assertOk()
            ->assertJsonPath('status', 'success')
            ->assertJsonPath('data.kelas_mutu', 'Mutu Tinggi')
            ->assertJsonPath('data.rekomendasi_grade', 'Grade A');

        $spkRes = $this->postJson('/api/spk/hitung-grade', [
            'c1_warna' => 5,
            'c2_kekeringan' => 4,
            'c3_aroma' => 5,
            'c4_kerapian' => 4,
        ]);

        $spkRes->assertOk()
            ->assertJsonPath('status', 'success')
            ->assertJsonPath('data.rekomendasi_grade', 'Grade A')
            ->assertJsonPath('data.rentang_harga_per_kg.acuan', 65000)
            ->assertJsonPath('data.bobot_kriteria.c1', 0.35);

        $this->assertGreaterThanOrEqual(0.85, $spkRes->json('data.skor_fuzzy_ahp'));

        // Uji validasi rentang skor 1..5
        $this->postJson('/api/spk/hitung-grade', [
            'c1_warna' => 6,
            'c2_kekeringan' => 4,
            'c3_aroma' => 5,
            'c4_kerapian' => 4,
        ])->assertStatus(400);

        $exportJson = $this->getJson('/api/dataset/export');
        $exportJson->assertOk()
            ->assertJsonPath('status', 'success');
        $this->assertGreaterThan(10, $exportJson->json('total_records'));

        $exportCsv = $this->get('/api/dataset/export?format=csv');
        $exportCsv->assertOk();
        $this->assertStringContainsString('text/csv', (string) $exportCsv->headers->get('Content-Type'));
    }

    public function test_seeder_awal_kosong_tanpa_transaksi_dan_bandol_sembarangan(): void
    {
        $this->seed(DatabaseSeeder::class);

        $res = $this->getJson('/api/beranda');
        $res->assertOk()
            ->assertJsonPath('data.ringkasan_hari_ini.total_tonase_kg', 0)
            ->assertJsonPath('data.ringkasan_hari_ini.total_nilai_pembelian', 0);

        $this->getJson('/api/bandol')
            ->assertOk()
            ->assertJsonCount(0, 'data');
    }
}
