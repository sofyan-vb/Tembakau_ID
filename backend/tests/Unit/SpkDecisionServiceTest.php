<?php

namespace Tests\Unit;

use App\Services\SpkDecisionService;
use Tests\TestCase;

class SpkDecisionServiceTest extends TestCase
{
    private SpkDecisionService $service;

    protected function setUp(): void
    {
        parent::setUp();
        $this->service = new SpkDecisionService;
    }

    public function test_fuzzy_ahp_grade_a_b_c_dan_bobot_konsisten(): void
    {
        $gradeA = $this->service->hitungFuzzyAhp(5, 4, 5, 4);
        $this->assertSame('Grade A', $gradeA['rekomendasi_grade']);
        $this->assertEqualsWithDelta(1.0, array_sum($gradeA['bobot_kriteria']), 0.0001);
        $this->assertSame(65000, $gradeA['rentang_harga_per_kg']['acuan']);

        $gradeB = $this->service->hitungFuzzyAhp(3, 3, 3, 3);
        $this->assertSame('Grade B', $gradeB['rekomendasi_grade']);
        $this->assertSame(50000, $gradeB['rentang_harga_per_kg']['acuan']);

        $gradeC = $this->service->hitungFuzzyAhp(1, 2, 1, 2);
        $this->assertSame('Grade C', $gradeC['rekomendasi_grade']);
        $this->assertSame(40000, $gradeC['rentang_harga_per_kg']['acuan']);
    }

    public function test_decision_tree_atribut_daun(): void
    {
        $tinggi = $this->service->prediksiMutuDecisionTree([
            'warna' => 'kuning keemasan',
            'kekeringan' => 'kering merata',
            'aroma' => 'harum tajam',
            'ketebalan' => 'rapi',
        ]);
        $this->assertSame('Mutu Tinggi', $tinggi['kelas_mutu']);
        $this->assertSame('Grade A', $tinggi['rekomendasi_grade']);

        $standar = $this->service->prediksiMutuDecisionTree([
            'warna' => 'gelap',
            'kekeringan' => 'lembap',
            'aroma' => 'lemah',
            'ketebalan' => 'kasar',
        ]);
        $this->assertSame('Mutu Standar', $standar['kelas_mutu']);
        $this->assertSame('Grade C', $standar['rekomendasi_grade']);
    }
}
