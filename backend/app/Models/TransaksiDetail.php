<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasOne;

class TransaksiDetail extends Model
{
    public $timestamps = false;

    protected $table = 'transaksi_detail';

    protected $fillable = [
        'id_transaksi',
        'id_grade',
        'kode_tali',
        'harga_per_kg',
        'berat_kotor_kg',
        'potongan_kg',
        'berat_bersih_kg',
        'subtotal',
    ];

    protected function casts(): array
    {
        return [
            'id_transaksi' => 'integer',
            'id_grade' => 'integer',
            'harga_per_kg' => 'integer',
            'berat_kotor_kg' => 'float',
            'potongan_kg' => 'float',
            'berat_bersih_kg' => 'float',
            'subtotal' => 'integer',
        ];
    }

    public function transaksi(): BelongsTo
    {
        return $this->belongsTo(Transaksi::class, 'id_transaksi');
    }

    public function grade(): BelongsTo
    {
        return $this->belongsTo(MasterGrade::class, 'id_grade');
    }

    public function penilaianMutu(): HasOne
    {
        return $this->hasOne(PenilaianMutuSpk::class, 'id_transaksi_detail');
    }
}
