<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class LanggananSaas extends Model
{
    public $timestamps = false;

    protected $table = 'langganan_saas';

    protected $fillable = [
        'nama_gudang',
        'nama_paket',
        'status_aktif',
        'kuota_baris_maks',
        'berlaku_hingga',
    ];

    protected function casts(): array
    {
        return [
            'status_aktif' => 'boolean',
            'kuota_baris_maks' => 'integer',
            'berlaku_hingga' => 'date',
        ];
    }
}
