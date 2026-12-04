<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

class MasterGrade extends Model
{
    public $timestamps = false;

    protected $table = 'master_grade';

    protected $fillable = [
        'kode_tali',
        'nama_grade',
        'harga_per_kg',
        'keterangan',
    ];

    protected function casts(): array
    {
        return [
            'harga_per_kg' => 'integer',
        ];
    }

    public function transaksiDetails(): HasMany
    {
        return $this->hasMany(TransaksiDetail::class, 'id_grade');
    }
}
