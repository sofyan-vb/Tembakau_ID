<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class PenilaianMutuSpk extends Model
{
    public const UPDATED_AT = null;

    protected $table = 'penilaian_mutu_spk';

    protected $fillable = [
        'id_transaksi_detail',
        'c1_warna',
        'c2_kekeringan',
        'c3_aroma',
        'c4_kerapian',
        'hasil_ba_mutu',
        'skor_fuzzy_ahp',
        'rekomendasi_grade',
    ];

    protected function casts(): array
    {
        return [
            'id_transaksi_detail' => 'integer',
            'skor_fuzzy_ahp' => 'float',
            'created_at' => 'datetime',
        ];
    }

    public function detail(): BelongsTo
    {
        return $this->belongsTo(TransaksiDetail::class, 'id_transaksi_detail');
    }
}
