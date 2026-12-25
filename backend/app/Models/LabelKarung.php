<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class LabelKarung extends Model
{
    public const UPDATED_AT = null;

    public const STATUS_TERSEDIA = 'TERSEDIA';

    public const STATUS_TERPAKAI = 'TERPAKAI';

    protected $table = 'label_karung';

    protected $fillable = [
        'kode_label',
        'id_bandol',
        'id_grade',
        'kode_tali',
        'harga_per_kg',
        'berat_kotor_kg',
        'potongan_kg',
        'berat_bersih_kg',
        'subtotal',
        'c1_warna',
        'c2_kekeringan',
        'c3_aroma',
        'c4_kerapian',
        'catatan',
        'status',
        'id_transaksi',
        'id_creator',
        'scanned_at',
    ];

    protected function casts(): array
    {
        return [
            'id_bandol' => 'integer',
            'id_grade' => 'integer',
            'harga_per_kg' => 'integer',
            'berat_kotor_kg' => 'float',
            'potongan_kg' => 'float',
            'berat_bersih_kg' => 'float',
            'subtotal' => 'integer',
            'c1_warna' => 'integer',
            'c2_kekeringan' => 'integer',
            'c3_aroma' => 'integer',
            'c4_kerapian' => 'integer',
            'id_transaksi' => 'integer',
            'id_creator' => 'integer',
            'scanned_at' => 'datetime',
            'created_at' => 'datetime',
        ];
    }

    public function bandol(): BelongsTo
    {
        return $this->belongsTo(MitraBandol::class, 'id_bandol');
    }

    public function grade(): BelongsTo
    {
        return $this->belongsTo(MasterGrade::class, 'id_grade');
    }

    public function transaksi(): BelongsTo
    {
        return $this->belongsTo(Transaksi::class, 'id_transaksi');
    }

    public function creator(): BelongsTo
    {
        return $this->belongsTo(User::class, 'id_creator');
    }
}
