<?php

namespace Tests\Feature;

use App\Models\MitraBandol;
use App\Models\Transaksi;
use App\Models\TransaksiDetail;
use Database\Seeders\DemoTransactionSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class PosTimbangTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(DemoTransactionSeeder::class);
    }

    public function test_bandol_dropdown_scan_dan_tambah_baru(): void
    {
        $this->getJson('/api/bandol?q=beni')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.barcode_id', 'BND-0824');

        $this->getJson('/api/bandol/scan/bnd-0824')
            ->assertOk()
            ->assertJsonPath('data.nama_bandol', 'Mas Beni');

        $this->getJson('/api/bandol/scan/BND-9999')
            ->assertNotFound();

        $createRes = $this->postJson('/api/bandol', [
            'nama_bandol' => 'Pak Joko',
            'no_hp' => '081299998888',
            'asal_daerah' => 'Bangkalan',
        ]);

        $createRes->assertCreated()
            ->assertJsonPath('status', 'success')
            ->assertJsonPath('data.nama_bandol', 'Pak Joko');

        $this->assertStringStartsWith('BND-', $createRes->json('data.barcode_id'));
    }

    public function test_master_grade_mengembalikan_referensi_harga(): void
    {
        $this->getJson('/api/master-grade')
            ->assertOk()
            ->assertJsonCount(3, 'data')
            ->assertJsonPath('data.0.kode_tali', 'TL-A01')
            ->assertJsonPath('data.0.harga_per_kg', 70000);
    }

    public function test_transaksi_mengunci_potongan_minus_2kg_di_server_dan_cetak_nota(): void
    {
        $bandol = MitraBandol::where('barcode_id', 'BND-0824')->firstOrFail();

        // Simulasi klien mencoba mengirim potongan_kg=0 dan subtotal palsu
        $res = $this->postJson('/api/transaksi?role=petugas', [
            'id_bandol' => $bandol->id,
            'items' => [
                [
                    'kode_tali' => 'TL-A01',
                    'harga_per_kg' => 50000,
                    'berat_kotor_kg' => 122,
                    'potongan_kg' => 0,
                    'berat_bersih_kg' => 122,
                    'subtotal' => 99999999,
                ],
                [
                    'kode_tali' => 'TL-A02',
                    'harga_per_kg' => 50000,
                    'berat_kotor_kg' => 122,
                ],
            ],
        ]);

        $res->assertCreated()
            ->assertJsonPath('status', 'success')
            ->assertJsonPath('data.nama_bandol', 'Mas Beni')
            ->assertJsonPath('data.total_kotor_kg', 244)
            ->assertJsonPath('data.total_potongan_kg', 4)
            ->assertJsonPath('data.total_bersih_kg', 240)
            ->assertJsonPath('data.total_harga', 12000000);

        $idTransaksi = $res->json('data.id_transaksi');
        $this->assertStringStartsWith('TBK-', $res->json('data.no_nota'));

        $notaRes = $this->getJson("/api/transaksi/{$idTransaksi}/nota");
        $notaRes->assertOk()
            ->assertJsonPath('data.bandol.nama_bandol', 'Mas Beni')
            ->assertJsonCount(2, 'data.items')
            ->assertJsonPath('data.items.0.potongan_kg', 2)
            ->assertJsonPath('data.items.0.berat_bersih_kg', 120)
            ->assertJsonPath('data.ringkasan.total_harga', 12000000);
    }

    public function test_validasi_berat_kotor_kurang_dari_atau_sama_dengan_2kg_ditolak_http_400(): void
    {
        $bandol = MitraBandol::firstOrFail();
        $initialCount = Transaksi::count();

        foreach ([2, 1.5, 0, -3] as $invalidWeight) {
            $res = $this->postJson('/api/transaksi?role=petugas', [
                'id_bandol' => $bandol->id,
                'items' => [
                    [
                        'kode_tali' => 'TL-A01',
                        'harga_per_kg' => 70000,
                        'berat_kotor_kg' => $invalidWeight,
                    ],
                ],
            ]);

            $res->assertStatus(400)
                ->assertJsonPath('status', 'error');
        }

        $this->assertSame($initialCount, Transaksi::count());
    }

    public function test_acid_rollback_jika_salah_satu_baris_gagal_diproses(): void
    {
        $bandol = MitraBandol::firstOrFail();
        $initialHeaderCount = Transaksi::count();
        $initialDetailCount = TransaksiDetail::count();

        $res = $this->postJson('/api/transaksi?role=petugas', [
            'id_bandol' => $bandol->id,
            'items' => [
                ['kode_tali' => 'TL-A01', 'harga_per_kg' => 70000, 'berat_kotor_kg' => 50],
                ['kode_tali' => 'TL-TIDAK-ADA', 'berat_kotor_kg' => 60],
            ],
        ]);

        $res->assertStatus(400);
        $this->assertSame($initialHeaderCount, Transaksi::count());
        $this->assertSame($initialDetailCount, TransaksiDetail::count());
    }

    public function test_hapus_transaksi_memperbarui_grafik_dan_ringkasan(): void
    {
        $bandol = MitraBandol::firstOrFail();
        $beforeBeranda = $this->getJson('/api/beranda')->json('data.ringkasan_hari_ini.total_tonase_kg');

        $createRes = $this->postJson('/api/transaksi?role=petugas', [
            'id_bandol' => $bandol->id,
            'items' => [
                ['kode_tali' => 'TL-A01', 'harga_per_kg' => 70000, 'berat_kotor_kg' => 52],
            ],
        ]);
        $createRes->assertCreated();
        $txId = (int) $createRes->json('data.id_transaksi');

        $afterAdd = $this->getJson('/api/beranda')->json('data.ringkasan_hari_ini.total_tonase_kg');
        $this->assertEqualsWithDelta($beforeBeranda + 50, $afterAdd, 0.01);

        $this->deleteJson("/api/transaksi/{$txId}?role=petugas")->assertOk();

        $afterDel = $this->getJson('/api/beranda')->json('data.ringkasan_hari_ini.total_tonase_kg');
        $this->assertEqualsWithDelta($beforeBeranda, $afterDel, 0.01);
        $this->deleteJson("/api/transaksi/{$txId}?role=petugas")->assertNotFound();
    }
}
