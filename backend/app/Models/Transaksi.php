<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Transaksi extends Model
{
    public $timestamps = false;

    protected $table = 'transaksi';

    protected $fillable = [
        'no_nota',
        'id_bandol',
        'id_petugas',
        'tanggal_waktu',
        'total_kotor_kg',
        'total_potongan_kg',
        'total_bersih_kg',
        'total_harga',
    ];

    protected function casts(): array
    {
        return [
            'id_bandol' => 'integer',
            'id_petugas' => 'integer',
            'tanggal_waktu' => 'datetime',
            'total_kotor_kg' => 'float',
            'total_potongan_kg' => 'float',
            'total_bersih_kg' => 'float',
            'total_harga' => 'integer',
        ];
    }

    public function bandol(): BelongsTo
    {
        return $this->belongsTo(MitraBandol::class, 'id_bandol');
    }

    public function petugas(): BelongsTo
    {
        return $this->belongsTo(User::class, 'id_petugas');
    }

    public function details(): HasMany
    {
        return $this->hasMany(TransaksiDetail::class, 'id_transaksi');
    }
}
