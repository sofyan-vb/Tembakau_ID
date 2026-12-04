<?php

namespace App\Services;

class SpkDecisionService
{
    /**
     * Triangular Fuzzy Number (TFN) defuzzified centroids (Center of Area)
     * for evaluation scale 1..5.
     */
    private const TFN_CENTROIDS = [
        1 => 0.2000, // [0.10, 0.20, 0.30]
        2 => 0.4000, // [0.25, 0.40, 0.55]
        3 => 0.6000, // [0.45, 0.60, 0.75]
        4 => 0.7900, // [0.68, 0.79, 0.90]
        5 => 0.9433, // [0.88, 0.95, 1.00]
    ];

    /**
     * Menghitung skor preferensi Fuzzy-AHP, rekomendasi Grade, dan rentang harga beli.
     *
     * @return array<string, mixed>
     */
    public function hitungFuzzyAhp(int $c1Warna, int $c2Kekeringan, int $c3Aroma, int $c4Kerapian): array
    {
        $weights = config('tembakau.fuzzy_ahp.bobot_kriteria', [
            'c1' => 0.35,
            'c2' => 0.30,
            'c3' => 0.20,
            'c4' => 0.15,
        ]);

        $score = ($weights['c1'] * self::TFN_CENTROIDS[$c1Warna])
            + ($weights['c2'] * self::TFN_CENTROIDS[$c2Kekeringan])
            + ($weights['c3'] * self::TFN_CENTROIDS[$c3Aroma])
            + ($weights['c4'] * self::TFN_CENTROIDS[$c4Kerapian]);

        $skorFuzzyAhp = round($score, 4);

        $grade = match (true) {
            $skorFuzzyAhp >= 0.7500 => 'Grade A',
            $skorFuzzyAhp >= 0.5500 => 'Grade B',
            default => 'Grade C',
        };

        $priceRanges = config('tembakau.fuzzy_ahp.rentang_harga');
        $rentangHarga = $priceRanges[$grade] ?? ['min' => 30000, 'max' => 44000, 'acuan' => 40000];

        return [
            'skor_fuzzy_ahp' => $skorFuzzyAhp,
            'rekomendasi_grade' => $grade,
            'rentang_harga_per_kg' => $rentangHarga,
            'bobot_kriteria' => $weights,
        ];
    }

    /**
     * Menjalankan klasifikasi mutu fisik daun tembakau berbasis Decision Tree.
     * Menerima atribut teks (warna, kekeringan, ketebalan, aroma) maupun numerik (1..5).
     *
     * @param  array<string, mixed>  $atribut
     * @return array<string, mixed>
     */
    public function prediksiMutuDecisionTree(array $atribut): array
    {
        $warna = $this->normalizeLevel($atribut['warna'] ?? $atribut['c1_warna'] ?? 3);
        $kekeringan = $this->normalizeLevel($atribut['kekeringan'] ?? $atribut['c2_kekeringan'] ?? 3);
        $aroma = $this->normalizeLevel($atribut['aroma'] ?? $atribut['c3_aroma'] ?? 3);
        $ketebalan = $this->normalizeLevel($atribut['ketebalan'] ?? $atribut['c4_kerapian'] ?? 3);

        $jalur = [];

        // Root Node: Warna Daun (Information Gain tertinggi)
        if ($warna === 'tinggi') {
            $jalur[] = 'Warna = Cerah / Kuning Keemasan (Tinggi)';
            if ($kekeringan === 'tinggi') {
                $jalur[] = 'Kekeringan = Kering Merata (Tinggi)';
                if ($aroma !== 'rendah') {
                    $jalur[] = 'Aroma = Harum / Khas';
                    $kelasMutu = 'Mutu Tinggi';
                    $grade = 'Grade A';
                    $confidence = 0.94;
                } else {
                    $jalur[] = 'Aroma = Lemah (Rendah)';
                    $kelasMutu = 'Mutu Sedang';
                    $grade = 'Grade B';
                    $confidence = 0.81;
                }
            } elseif ($kekeringan === 'sedang') {
                $jalur[] = 'Kekeringan = Sedang';
                if ($aroma === 'tinggi' && $ketebalan !== 'rendah') {
                    $jalur[] = 'Aroma = Tajam & Ketebalan = Baik';
                    $kelasMutu = 'Mutu Tinggi';
                    $grade = 'Grade A';
                    $confidence = 0.86;
                } else {
                    $jalur[] = 'Aroma/Ketebalan = Sedang';
                    $kelasMutu = 'Mutu Sedang';
                    $grade = 'Grade B';
                    $confidence = 0.84;
                }
            } else {
                $jalur[] = 'Kekeringan = Lembap (Rendah)';
                $kelasMutu = 'Mutu Standar';
                $grade = 'Grade C';
                $confidence = 0.88;
            }
        } elseif ($warna === 'sedang') {
            $jalur[] = 'Warna = Kuning Kecoklatan (Sedang)';
            if ($kekeringan !== 'rendah' && $aroma !== 'rendah') {
                $jalur[] = 'Kekeringan & Aroma = Memenuhi Standar';
                $kelasMutu = 'Mutu Sedang';
                $grade = 'Grade B';
                $confidence = $ketebalan === 'tinggi' ? 0.87 : 0.82;
            } else {
                $jalur[] = 'Kekeringan atau Aroma = Kurang (Rendah)';
                $kelasMutu = 'Mutu Standar';
                $grade = 'Grade C';
                $confidence = 0.85;
            }
        } else {
            $jalur[] = 'Warna = Gelap / Kusam (Rendah)';
            if ($kekeringan === 'tinggi' && $aroma === 'tinggi') {
                $jalur[] = 'Kekeringan & Aroma = Tinggi (Kompensasi)';
                $kelasMutu = 'Mutu Sedang';
                $grade = 'Grade B';
                $confidence = 0.76;
            } else {
                $jalur[] = 'Kekeringan/Aroma = Standar';
                $kelasMutu = 'Mutu Standar';
                $grade = 'Grade C';
                $confidence = 0.91;
            }
        }

        return [
            'kelas_mutu' => $kelasMutu,
            'rekomendasi_grade' => $grade,
            'confidence' => $confidence,
            'atribut_ternormalisasi' => [
                'warna' => $warna,
                'kekeringan' => $kekeringan,
                'aroma' => $aroma,
                'ketebalan' => $ketebalan,
            ],
            'jalur_keputusan' => $jalur,
        ];
    }

    private function normalizeLevel(mixed $value): string
    {
        if (is_numeric($value)) {
            $num = (int) $value;

            return match (true) {
                $num >= 4 => 'tinggi',
                $num === 3 => 'sedang',
                default => 'rendah',
            };
        }

        $text = strtolower(trim((string) $value));

        $highKeywords = ['tinggi', 'sangat', 'keemasan', 'cerah', 'merata', 'harum', 'tajam', 'khas', 'rapi', 'tebal', 'baik', 'optimal', 'kering'];
        foreach ($highKeywords as $kw) {
            if ($text === $kw || str_contains($text, $kw)) {
                if (str_contains($text, 'kurang') || str_contains($text, 'tidak') || str_contains($text, 'setengah')) {
                    return 'sedang';
                }

                return 'tinggi';
            }
        }

        $mediumKeywords = ['sedang', 'cukup', 'kecoklatan', 'normal', 'standar'];
        foreach ($mediumKeywords as $kw) {
            if (str_contains($text, $kw)) {
                return 'sedang';
            }
        }

        return 'rendah';
    }
}
