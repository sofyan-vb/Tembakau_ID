<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

class MitraBandol extends Model
{
    public const UPDATED_AT = null;

    protected $table = 'mitra_bandol';

    protected $fillable = [
        'barcode_id',
        'nama_bandol',
        'no_hp',
        'asal_daerah',
    ];

    protected function casts(): array
    {
        return [
            'created_at' => 'datetime',
        ];
    }

    public function transaksi(): HasMany
    {
        return $this->hasMany(Transaksi::class, 'id_bandol');
    }
}
