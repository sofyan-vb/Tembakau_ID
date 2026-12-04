<?php

return [
    /*
    |--------------------------------------------------------------------------
    | Aturan Bisnis Pos Timbang
    |--------------------------------------------------------------------------
    */
    'potongan_per_karung_kg' => 2.00,
    'berat_kotor_minimum_kg' => 2.00,
    'nota_prefix' => 'TBK',

    /*
    |--------------------------------------------------------------------------
    | Kontrol Akses Pengembangan (Rule 6 Dokumen Teknis)
    |--------------------------------------------------------------------------
    */
    'api_require_auth' => (bool) env('API_REQUIRE_AUTH', false),
    'dev_role_switch' => (bool) env('DEV_ROLE_SWITCH', true),

    /*
    |--------------------------------------------------------------------------
    | Parameter SPK Fuzzy-AHP (Kriteria C1-C4)
    |--------------------------------------------------------------------------
    */
    'fuzzy_ahp' => [
        'bobot_kriteria' => [
            'c1' => 0.35, // Warna Daun
            'c2' => 0.30, // Kekeringan
            'c3' => 0.20, // Aroma
            'c4' => 0.15, // Kerapian / Ketebalan Rajangan
        ],
        'rentang_harga' => [
            'Grade A' => ['min' => 60000, 'max' => 70000, 'acuan' => 65000],
            'Grade B' => ['min' => 45000, 'max' => 59000, 'acuan' => 50000],
            'Grade C' => ['min' => 30000, 'max' => 44000, 'acuan' => 40000],
        ],
    ],
];
