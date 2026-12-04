<?php

namespace App\Services;

use App\Models\LanggananSaas;
use App\Models\Transaksi;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Support\Facades\DB;

class BiAnalyticsService
{
    private const DAY_LABELS = [
        1 => 'Sen',
        2 => 'Sel',
        3 => 'Rab',
        4 => 'Kam',
        5 => 'Jum',
        6 => 'Sab',
        7 => 'Min',
    ];

    /**
     * Mengembalikan ringkasan KPI harian dan grafik 7 hari terakhir (zero-filled).
     *
     * @return array<string, mixed>
     */
    public function getBerandaData(User $user): array
    {
        $now = Carbon::now('Asia/Jakarta');
        $today = $now->toDateString();
        $startToday = $now->copy()->startOfDay()->format('Y-m-d H:i:s');
        $endToday = $now->copy()->endOfDay()->format('Y-m-d H:i:s');

        $summary = Transaksi::query()
            ->whereBetween('tanggal_waktu', [$startToday, $endToday])
            ->selectRaw('COALESCE(SUM(total_bersih_kg), 0) as total_tonase_kg')
            ->selectRaw('COUNT(DISTINCT id_bandol) as jumlah_bandol')
            ->selectRaw('COALESCE(SUM(total_harga), 0) as total_nilai_pembelian')
            ->first();

        $totalTonase = round((float) ($summary->total_tonase_kg ?? 0), 2);
        $jumlahBandol = (int) ($summary->jumlah_bandol ?? 0);
        $totalNilai = (int) ($summary->total_nilai_pembelian ?? 0);
        $estimasiHpp = $totalTonase > 0 ? (int) round($totalNilai / $totalTonase) : 0;

        $startSevenDays = $now->copy()->subDays(6)->startOfDay()->format('Y-m-d H:i:s');

        $rowsPerDay = Transaksi::query()
            ->whereBetween('tanggal_waktu', [$startSevenDays, $endToday])
            ->selectRaw('DATE(tanggal_waktu) as tgl')
            ->selectRaw('COALESCE(SUM(total_bersih_kg), 0) as total_kg')
            ->groupByRaw('DATE(tanggal_waktu)')
            ->pluck('total_kg', 'tgl');

        $grafik7Hari = [];
        for ($offset = 6; $offset >= 0; $offset--) {
            $date = $now->copy()->subDays($offset);
            $dateString = $date->toDateString();
            $grafik7Hari[] = [
                'tanggal' => $dateString,
                'label' => self::DAY_LABELS[$date->dayOfWeekIso],
                'total_kg' => round((float) ($rowsPerDay[$dateString] ?? 0), 2),
            ];
        }

        return [
            'user' => [
                'nama' => $user->nama,
                'role' => $user->role,
                'shift' => $user->shift,
                'foto_profil' => $user->foto_profil,
            ],
            'tanggal_server' => $today,
            'ringkasan_hari_ini' => [
                'total_tonase_kg' => $totalTonase,
                'jumlah_bandol' => $jumlahBandol,
                'total_nilai_pembelian' => $totalNilai,
                'estimasi_hpp_per_kg' => $estimasiHpp,
            ],
            'grafik_7_hari' => $grafik7Hari,
        ];
    }

    /**
     * Rekap setoran harian yang dikelompokkan per mitra bandol.
     *
     * @return array<string, mixed>
     */
    public function getRekapHarian(?string $tanggal = null): array
    {
        $targetDate = $tanggal
            ? Carbon::parse($tanggal, 'Asia/Jakarta')
            : Carbon::now('Asia/Jakarta');

        $startDay = $targetDate->copy()->startOfDay()->format('Y-m-d H:i:s');
        $endDay = $targetDate->copy()->endOfDay()->format('Y-m-d H:i:s');

        $rows = DB::table('transaksi as t')
            ->join('mitra_bandol as mb', 'mb.id', '=', 't.id_bandol')
            ->whereBetween('t.tanggal_waktu', [$startDay, $endDay])
            ->groupBy('mb.id', 'mb.barcode_id', 'mb.nama_bandol')
            ->select([
                'mb.id as id_bandol',
                'mb.barcode_id',
                'mb.nama_bandol',
            ])
            ->selectRaw('COUNT(t.id) as jumlah_transaksi')
            ->selectRaw('COALESCE(SUM(t.total_bersih_kg), 0) as total_bersih_kg')
            ->selectRaw('COALESCE(SUM(t.total_harga), 0) as total_harga')
            ->orderByDesc('total_bersih_kg')
            ->get()
            ->map(static fn (object $row): array => [
                'id_bandol' => (int) $row->id_bandol,
                'barcode_id' => $row->barcode_id,
                'nama_bandol' => $row->nama_bandol,
                'jumlah_transaksi' => (int) $row->jumlah_transaksi,
                'total_bersih_kg' => round((float) $row->total_bersih_kg, 2),
                'total_harga' => (int) $row->total_harga,
            ])
            ->values()
            ->all();

        $daftarTransaksi = Transaksi::with('bandol')
            ->whereBetween('tanggal_waktu', [$startDay, $endDay])
            ->orderByDesc('tanggal_waktu')
            ->get()
            ->map(static function (Transaksi $tx): array {
                $waktu = $tx->tanggal_waktu->setTimezone('Asia/Jakarta');

                return [
                    'id_transaksi' => $tx->id,
                    'no_nota' => $tx->no_nota,
                    'id_bandol' => $tx->id_bandol,
                    'barcode_id' => $tx->bandol?->barcode_id ?? '-',
                    'nama_bandol' => $tx->bandol?->nama_bandol ?? '-',
                    'waktu' => $waktu->format('H:i').' WIB',
                    'total_bersih_kg' => round((float) $tx->total_bersih_kg, 2),
                    'total_harga' => (int) $tx->total_harga,
                ];
            })
            ->values()
            ->all();

        return [
            'tanggal' => $targetDate->toDateString(),
            'data' => $rows,
            'daftar_transaksi' => $daftarTransaksi,
        ];
    }

    /**
     * Menghitung rata-rata HPP beli per kg dan distribusi volume per Grade (A, B, C).
     *
     * @return array<string, mixed>
     */
    public function getHppTren(?string $tanggalMulai = null, ?string $tanggalSelesai = null): array
    {
        $end = $tanggalSelesai
            ? Carbon::parse($tanggalSelesai, 'Asia/Jakarta')->endOfDay()
            : Carbon::now('Asia/Jakarta')->endOfDay();

        $start = $tanggalMulai
            ? Carbon::parse($tanggalMulai, 'Asia/Jakarta')->startOfDay()
            : $end->copy()->subDays(6)->startOfDay();

        $startStr = $start->format('Y-m-d H:i:s');
        $endStr = $end->format('Y-m-d H:i:s');

        $overall = Transaksi::query()
            ->whereBetween('tanggal_waktu', [$startStr, $endStr])
            ->selectRaw('COALESCE(SUM(total_bersih_kg), 0) as total_bersih_kg')
            ->selectRaw('COALESCE(SUM(total_harga), 0) as total_harga')
            ->selectRaw('COUNT(id) as total_transaksi')
            ->first();

        $totalBersih = round((float) ($overall->total_bersih_kg ?? 0), 2);
        $totalHarga = (int) ($overall->total_harga ?? 0);
        $rataHpp = $totalBersih > 0 ? (int) round($totalHarga / $totalBersih) : 0;

        $gradeRows = DB::table('transaksi_detail as td')
            ->join('transaksi as t', 't.id', '=', 'td.id_transaksi')
            ->leftJoin('master_grade as mg', 'mg.id', '=', 'td.id_grade')
            ->whereBetween('t.tanggal_waktu', [$startStr, $endStr])
            ->groupByRaw("COALESCE(mg.nama_grade, 'Lainnya')")
            ->selectRaw("COALESCE(mg.nama_grade, 'Lainnya') as nama_grade")
            ->selectRaw('COALESCE(SUM(td.berat_bersih_kg), 0) as total_kg')
            ->selectRaw('COALESCE(SUM(td.subtotal), 0) as total_nilai')
            ->selectRaw('COUNT(td.id) as jumlah_karung')
            ->get()
            ->keyBy('nama_grade');

        $distribusiGrade = [];
        foreach (['Grade A', 'Grade B', 'Grade C'] as $gradeName) {
            $row = $gradeRows->get($gradeName);
            $kg = round((float) ($row->total_kg ?? 0), 2);
            $distribusiGrade[] = [
                'nama_grade' => $gradeName,
                'total_kg' => $kg,
                'persentase' => $totalBersih > 0 ? round(($kg / $totalBersih) * 100, 2) : 0.0,
                'total_nilai' => (int) ($row->total_nilai ?? 0),
                'jumlah_karung' => (int) ($row->jumlah_karung ?? 0),
            ];
        }

        $trenHarian = Transaksi::query()
            ->whereBetween('tanggal_waktu', [$startStr, $endStr])
            ->selectRaw('DATE(tanggal_waktu) as tanggal')
            ->selectRaw('COALESCE(SUM(total_bersih_kg), 0) as total_kg')
            ->selectRaw('COALESCE(SUM(total_harga), 0) as total_harga')
            ->groupByRaw('DATE(tanggal_waktu)')
            ->orderBy('tanggal')
            ->get()
            ->map(static function (object $row): array {
                $kg = round((float) $row->total_kg, 2);
                $harga = (int) $row->total_harga;

                return [
                    'tanggal' => $row->tanggal,
                    'total_kg' => $kg,
                    'total_harga' => $harga,
                    'hpp_per_kg' => $kg > 0 ? (int) round($harga / $kg) : 0,
                ];
            })
            ->values()
            ->all();

        return [
            'periode' => [
                'tanggal_mulai' => $start->toDateString(),
                'tanggal_selesai' => $end->toDateString(),
            ],
            'ringkasan' => [
                'total_transaksi' => (int) ($overall->total_transaksi ?? 0),
                'total_bersih_kg' => $totalBersih,
                'total_nilai_pembelian' => $totalHarga,
                'rata_rata_hpp_per_kg' => $rataHpp,
            ],
            'distribusi_grade' => $distribusiGrade,
            'tren_harian' => $trenHarian,
        ];
    }

    /**
     * Mengembalikan profil pemilik gudang, status layanan SaaS, dan pemakaian kuota cloud.
     *
     * @return array<string, mixed>
     */
    public function getProfilSaas(User $currentUser): array
    {
        $pemilik = User::where('role', 'pemilik')->first() ?? $currentUser;
        $langganan = LanggananSaas::first();

        $totalBarisTransaksi = DB::table('transaksi')->count() + DB::table('transaksi_detail')->count();
        $kuotaMaks = (int) ($langganan?->kuota_baris_maks ?? 10000);
        $persentase = $kuotaMaks > 0
            ? min(100.0, round(($totalBarisTransaksi / $kuotaMaks) * 100, 2))
            : 0.0;

        $statusAktif = (bool) ($langganan?->status_aktif ?? true);
        $namaPaket = $langganan?->nama_paket ?? 'Premium Enterprise';

        return [
            'pemilik' => [
                'id' => $pemilik->id,
                'nama' => $pemilik->nama,
                'username' => $pemilik->username,
                'role' => $pemilik->role,
                'shift' => $pemilik->shift,
                'foto_profil' => $pemilik->foto_profil,
            ],
            'pengguna_aktif' => [
                'id' => $currentUser->id,
                'nama' => $currentUser->nama,
                'role' => $currentUser->role,
                'shift' => $currentUser->shift,
                'foto_profil' => $currentUser->foto_profil,
            ],
            'layanan_saas' => [
                'nama_gudang' => $langganan?->nama_gudang ?? 'Gudang TembakauID',
                'nama_paket' => $namaPaket,
                'status_aktif' => $statusAktif,
                'label_status' => sprintf('%s - %s', $namaPaket, $statusAktif ? 'AKTIF' : 'NONAKTIF'),
                'berlaku_hingga' => $langganan?->berlaku_hingga?->toDateString(),
                'total_baris_tersimpan' => $totalBarisTransaksi,
                'kuota_baris_maks' => $kuotaMaks,
                'persentase_kuota' => $persentase,
            ],
        ];
    }
}
