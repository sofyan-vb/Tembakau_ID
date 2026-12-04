# Dokumentasi Backend & Kontrak REST API — TembakauID

Dokumentasi teknis lengkap untuk integrasi **Frontend Flutter (Desktop Petugas Gudang & Mobile Pemilik Gudang)** dengan **Backend Laravel 12 REST API**.

---

## 1. Informasi Server & Lingkungan (Environment)

| Parameter | Nilai / Pengaturan |
| :--- | :--- |
| **Framework Backend** | Laravel v12.12.2 (`laravel/framework` v12.74.0) + Laravel Sanctum v4.5.0 |
| **Database** | MySQL / MariaDB (`DB_DATABASE=tembakauid`, `DB_TIMEZONE=+07:00`) |
| **Zona Waktu Server** | `Asia/Jakarta` (WIB / UTC+7) |
| **Format Pertukaran Data** | `JSON` (`UTF-8`), kecuali endpoint export CSV (`text/csv; charset=UTF-8`) |
| **CORS** | Aktif untuk `api/*` (`allowed_origins: *`, `allowed_methods: *`, `allowed_headers: *`) |

### Base URL per Target Platform Flutter
Jalankan server backend dengan perintah berikut agar dapat diakses baik dari perangkat lokal maupun emulator/perangkat Wi-Fi:
```powershell
cd d:\TEMBAKAUID\backend
php artisan serve --host=0.0.0.0 --port=8000
```

| Target Klien Flutter | Base URL API |
| :--- | :--- |
| **Flutter Desktop (Windows/macOS) & Web** | `http://127.0.0.1:8000/api` |
| **Flutter Android Emulator** | `http://10.0.2.2:8000/api` |
| **Perangkat Android/iOS Fisik (1 Wi-Fi)** | `http://<IP_LAN_KOMPUTER>:8000/api` |

---

## 2. Persiapan Database MySQL & Akun Uji Awal

Pastikan **MySQL di Laragon** sudah dijalankan, kemudian buat database `tembakauid` dan jalankan migrasi beserta *seeder*:

```sql
CREATE DATABASE tembakauid CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
```

```powershell
cd d:\TEMBAKAUID\backend
php artisan migrate --seed
```

### Data Awal Hasil Seeder (`DatabaseSeeder`)
- **Akun Uji Login**:
  | Peran (`role`) | Nama | Username | Password | Shift |
  | :--- | :--- | :--- | :--- | :--- |
  | `pemilik` | `Bapak Samsul` | `samsul` | `password123` | `Shift Pagi` |
  | `petugas` | `Petugas Sortir` | `petugas` | `password123` | `Shift Pagi` |
- **Master Grade**:
  - `TL-A01` — `Grade A` (`Rp 70.000/kg`)
  - `TL-B01` — `Grade B` (`Rp 50.000/kg`)
  - `TL-C01` — `Grade C` (`Rp 40.000/kg`)
- **Mitra Bandol Awal**:
  - `BND-0824` — `Mas Beni` (`Pamekasan`)
  - `BND-0825` — `Pak Mat` (`Sumenep`)
  - `BND-0826` — `Haji Mansur` (`Sampang`)
- **Layanan SaaS**: `Gudang Tembakau Bapak Samsul` — Paket `Premium Enterprise` (`status_aktif: true`, `kuota_baris_maks: 10000`).
- **Transaksi Dummy**: 12 transaksi tersebar dalam 7 hari terakhir (H-5 sengaja dikosongkan untuk pengujian grafik *zero-fill*).

---

## 3. Autentikasi, Role Switcher, & Header Standar

### Header Wajib dari Flutter
```http
Accept: application/json
Content-Type: application/json
Authorization: Bearer <token_sanctum>
```

### Mode Autentikasi (`ResolveApiUser`)
1. **Mode Produksi / Dengan Token Login (`Authorization: Bearer <token>`)**:
   - Token divalidasi melalui Laravel Sanctum.
   - Jika token salah/kedaluwarsa $\rightarrow$ `401 Unauthorized`.
   - Endpoint khusus pemilik (`/api/bi/hpp-tren` dan `/api/profil-saas`) menolak akun ber-role `petugas` dengan `403 Forbidden`.
2. **Mode Pengalihan Peran Pengembangan (Dev Mode)**:
   - Selama `API_REQUIRE_AUTH=false` dan `DEV_ROLE_SWITCH=true` di `.env`, jika request Flutter belum menyertakan `Authorization` header, backend dapat menerima query `?role=petugas` / `?role=pemilik` atau header `X-Dev-Role: petugas|pemilik`.
   - Untuk mengunci penuh agar semua endpoint wajib login (tahap produksi), ubah di `backend/.env`:
     ```env
     API_REQUIRE_AUTH=true
     DEV_ROLE_SWITCH=false
     ```

---

## 4. Konvensi Status HTTP & Tipe Data JSON (Untuk Dart Model)

| Kode HTTP | Keterangan | Bentuk Payload Error |
| :--- | :--- | :--- |
| `200 OK` | Permintaan berhasil | `{ "status": "success", "data": ... }` |
| `201 Created` | Data baru berhasil disimpan | `{ "status": "success", "message": "...", "data": ... }` |
| `400 Bad Request` | Validasi input/bisnis gagal (mis. `berat_kotor_kg <= 2`, format tanggal salah) | `{ "status": "error", "message": "...", "errors": { ... } }` |
| `401 Unauthorized` | Token tidak valid / login gagal / belum login saat mode strict | `{ "status": "error", "message": "..." }` |
| `403 Forbidden` | Peran `petugas` mengakses endpoint khusus `pemilik` | `{ "status": "error", "message": "..." }` |
| `404 Not Found` | Data bandol atau transaksi tidak ditemukan | `{ "status": "error", "message": "..." }` |
| `422 Unprocessable` | Field wajib `POST /api/auth/login` tidak dikirim | `{ "message": "...", "errors": { ... } }` |

**Catatan Penting Parsing Dart (`fromJson`)**:
- Field berat (`total_tonase_kg`, `berat_kotor_kg`, `potongan_kg`, `berat_bersih_kg`, `skor_fuzzy_ahp`, `persentase`) bertipe angka desimal (`double` / `num` di Dart — gunakan `(json['berat_bersih_kg'] as num).toDouble()` agar aman menerima `120` maupun `120.5`).
- Field rupiah, ID, dan jumlah (`id`, `harga_per_kg`, `subtotal`, `total_harga`, `estimasi_hpp_per_kg`, `jumlah_bandol`) bertipe `int`.
- Semua agregasi harian bernilai `0` (bukan `null`) saat belum ada transaksi.

---

## 5. Daftar Lengkap & Kontrak Detail Endpoint API

### Endpoint Cek Status API
- `GET /api` — Mengembalikan status layanan, zona waktu (`Asia/Jakarta`), waktu server, dan daftar seluruh endpoint yang tersedia.

### A. Modul Autentikasi

#### 1. `POST /api/auth/login`
Memverifikasi kredensial pengguna dan mengembalikan token Sanctum beserta profil & peran (`petugas` / `pemilik`).
- **Akses**: Publik
- **Request Body**:
  ```json
  {
    "username": "samsul",
    "password": "password123"
  }
  ```
- **Response `200 OK`**:
  ```json
  {
    "status": "success",
    "message": "Login berhasil.",
    "data": {
      "token": "1|xYzAbCdEfGhIjKlMnOpQrStUvWxYz",
      "token_type": "Bearer",
      "user": {
        "id": 1,
        "nama": "Bapak Samsul",
        "username": "samsul",
        "role": "pemilik",
        "shift": "Shift Pagi"
      }
    }
  }
  ```
- **Response `401 Unauthorized`**:
  ```json
  {
    "status": "error",
    "message": "Username atau password salah."
  }
  ```

#### 2. `POST /api/auth/logout`
Menghapus token sesi aktif saat ini.
- **Akses**: Wajib `Authorization: Bearer <token>` (`auth:sanctum`)
- **Response `200 OK`**:
  ```json
  {
    "status": "success",
    "message": "Logout berhasil. Sesi token telah dihapus."
  }
  ```

#### 3. `GET /api/auth/me`
Mengambil data profil pengguna aktif berdasarkan token (cocok untuk validasi sesi saat *splash screen* Flutter).
- **Akses**: `ResolveApiUser`
- **Response `200 OK`**:
  ```json
  {
    "status": "success",
    "data": {
      "id": 1,
      "nama": "Bapak Samsul",
      "username": "samsul",
      "role": "pemilik",
      "shift": "Shift Pagi"
    }
  }
  ```

---

### B. Modul Business Intelligence (BI) & Monitoring

#### 4. `GET /api/beranda`
Menyuplai data **Desktop Beranda Awal** (Petugas) dan **Mobile Home** (Pemilik): informasi shift/pengguna, tanggal server WIB, KPI harian, dan grafik 7 hari terakhir (*zero-filled*).
- **Akses**: `ResolveApiUser` (mendukung `?role=petugas` atau `?role=pemilik` saat dev)
- **Response `200 OK`**:
  ```json
  {
    "status": "success",
    "data": {
      "user": {
        "nama": "Bapak Samsul",
        "role": "pemilik",
        "shift": "Shift Pagi"
      },
      "tanggal_server": "2026-11-30",
      "ringkasan_hari_ini": {
        "total_tonase_kg": 420,
        "jumlah_bandol": 2,
        "total_nilai_pembelian": 21660000,
        "estimasi_hpp_per_kg": 51571
      },
      "grafik_7_hari": [
        { "tanggal": "2026-11-24", "label": "Sel", "total_kg": 260 },
        { "tanggal": "2026-11-25", "label": "Rab", "total_kg": 0 },
        { "tanggal": "2026-11-26", "label": "Kam", "total_kg": 300 },
        { "tanggal": "2026-11-27", "label": "Jum", "total_kg": 230 },
        { "tanggal": "2026-11-28", "label": "Sab", "total_kg": 250 },
        { "tanggal": "2026-11-29", "label": "Min", "total_kg": 310 },
        { "tanggal": "2026-11-30", "label": "Sen", "total_kg": 420 }
      ]
    }
  }
  ```

#### 5. `GET /api/rekap-harian`
Menampilkan rekapitulasi setoran yang dikelompokkan per mitra bandol untuk layar **Desktop Rekap Hari Ini** & **Mobile Tab Rekap**.
- **Akses**: `ResolveApiUser`
- **Query Params**:
  - `tanggal` (opsional, format `YYYY-MM-DD`, default hari ini WIB).
- **Response `200 OK`**:
  ```json
  {
    "status": "success",
    "tanggal": "2026-11-30",
    "data": [
      {
        "id_bandol": 1,
        "barcode_id": "BND-0824",
        "nama_bandol": "Mas Beni",
        "jumlah_transaksi": 1,
        "total_bersih_kg": 240,
        "total_harga": 12000000
      },
      {
        "id_bandol": 2,
        "barcode_id": "BND-0825",
        "nama_bandol": "Pak Mat",
        "jumlah_transaksi": 1,
        "total_bersih_kg": 180,
        "total_harga": 9660000
      }
    ]
  }
  ```
- **Response `400 Bad Request`** (jika format `?tanggal` salah):
  ```json
  {
    "status": "error",
    "message": "Format parameter tanggal harus YYYY-MM-DD.",
    "errors": { "tanggal": ["..."] }
  }
  ```

#### 6. `GET /api/bi/hpp-tren`
Menghitung rata-rata HPP beli per kg ($\frac{\sum \text{total\_harga}}{\sum \text{total\_bersih\_kg}}$), distribusi volume per Grade (A, B, C), dan tren harian.
- **Akses**: Khusus peran `pemilik` (`403 Forbidden` jika diakses token `petugas`)
- **Query Params** (opsional, default 7 hari terakhir):
  - `tanggal_mulai` (`YYYY-MM-DD`)
  - `tanggal_selesai` (`YYYY-MM-DD`)
- **Response `200 OK`**:
  ```json
  {
    "status": "success",
    "data": {
      "periode": {
        "tanggal_mulai": "2026-11-24",
        "tanggal_selesai": "2026-11-30"
      },
      "ringkasan": {
        "total_transaksi": 12,
        "total_bersih_kg": 1770,
        "total_nilai_pembelian": 96320000,
        "rata_rata_hpp_per_kg": 54418
      },
      "distribusi_grade": [
        { "nama_grade": "Grade A", "total_kg": 550, "persentase": 31.07, "total_nilai": 38500000, "jumlah_karung": 6 },
        { "nama_grade": "Grade B", "total_kg": 830, "persentase": 46.89, "total_nilai": 41500000, "jumlah_karung": 9 },
        { "nama_grade": "Grade C", "total_kg": 390, "persentase": 22.03, "total_nilai": 15600000, "jumlah_karung": 4 }
      ],
      "tren_harian": [
        { "tanggal": "2026-11-24", "total_kg": 260, "total_harga": 13200000, "hpp_per_kg": 50769 }
      ]
    }
  }
  ```

#### 7. `GET /api/profil-saas`
Mengembalikan data pemilik gudang, pengguna aktif, status paket SaaS, dan persentase pemakaian baris transaksi terhadap kuota untuk layar **Mobile Tab Profil & SaaS**.
- **Akses**: Khusus peran `pemilik` (`403 Forbidden` jika diakses token `petugas`)
- **Response `200 OK`**:
  ```json
  {
    "status": "success",
    "data": {
      "pemilik": {
        "id": 1,
        "nama": "Bapak Samsul",
        "username": "samsul",
        "role": "pemilik",
        "shift": "Shift Pagi"
      },
      "pengguna_aktif": {
        "id": 1,
        "nama": "Bapak Samsul",
        "role": "pemilik",
        "shift": "Shift Pagi"
      },
      "layanan_saas": {
        "nama_gudang": "Gudang Tembakau Bapak Samsul",
        "nama_paket": "Premium Enterprise",
        "status_aktif": true,
        "label_status": "Premium Enterprise - AKTIF",
        "berlaku_hingga": "2027-11-30",
        "total_baris_tersimpan": 31,
        "kuota_baris_maks": 10000,
        "persentase_kuota": 0.31
      }
    }
  }
  ```

---

### C. Modul e-Business (Pos Timbang & Mitra Bandol)

#### 8. `GET /api/bandol`
Mengembalikan daftar mitra bandol untuk dropdown pada **Desktop Langkah 1 (Identifikasi)**.
- **Akses**: `ResolveApiUser`
- **Query Params**: `q` (opsional, mencari di `nama_bandol`, `barcode_id`, atau `asal_daerah`).
- **Response `200 OK`**:
  ```json
  {
    "status": "success",
    "data": [
      {
        "id": 3,
        "barcode_id": "BND-0826",
        "nama_bandol": "Haji Mansur",
        "no_hp": "081234567803",
        "asal_daerah": "Sampang",
        "label": "Haji Mansur (BND-0826)"
      },
      {
        "id": 1,
        "barcode_id": "BND-0824",
        "nama_bandol": "Mas Beni",
        "no_hp": "081234567801",
        "asal_daerah": "Pamekasan",
        "label": "Mas Beni (BND-0824)"
      }
    ]
  }
  ```

#### 9. `GET /api/bandol/scan/{barcode_id}`
Pencarian 1 mitra bandol berdasarkan hasil scan barcode/QR kartu mitra (pencarian tidak peka huruf besar/kecil).
- **Akses**: `ResolveApiUser`
- **Contoh**: `GET /api/bandol/scan/BND-0824`
- **Response `200 OK`**:
  ```json
  {
    "status": "success",
    "data": {
      "id": 1,
      "barcode_id": "BND-0824",
      "nama_bandol": "Mas Beni",
      "no_hp": "081234567801",
      "asal_daerah": "Pamekasan"
    }
  }
  ```
- **Response `404 Not Found`**:
  ```json
  {
    "status": "error",
    "message": "Mitra bandol dengan barcode BND-9999 tidak ditemukan."
  }
  ```

#### 10. `POST /api/bandol`
Menyimpan mitra bandol baru dari **Pop-Up Tambah Mitra Baru**. Jika `barcode_id` dikosongkan, backend otomatis menghasilkan kode unik `BND-XXXX`.
- **Akses**: `ResolveApiUser`
- **Request Body**:
  ```json
  {
    "nama_bandol": "Pak Joko",
    "no_hp": "081299998888",
    "asal_daerah": "Bangkalan",
    "barcode_id": null
  }
  ```
  - Validasi: `nama_bandol` wajib (maks 100), `barcode_id` unik (maks 30, opsional), `no_hp` (maks 25, opsional), `asal_daerah` (maks 100, opsional).
- **Response `201 Created`**:
  ```json
  {
    "status": "success",
    "message": "Mitra bandol baru berhasil ditambahkan.",
    "data": {
      "id": 4,
      "barcode_id": "BND-0827",
      "nama_bandol": "Pak Joko",
      "no_hp": "081299998888",
      "asal_daerah": "Bangkalan"
    }
  }
  ```

#### 11. `GET /api/master-grade`
Mengembalikan daftar kode tali, nama grade, dan harga baku untuk **Desktop Langkah 2 (Tabel Sortir & Timbang)**.
- **Akses**: `ResolveApiUser`
- **Response `200 OK`**:
  ```json
  {
    "status": "success",
    "data": [
      {
        "id": 1,
        "kode_tali": "TL-A01",
        "nama_grade": "Grade A",
        "harga_per_kg": 70000,
        "keterangan": "Daun kuning keemasan, kering merata, aroma khas kuat"
      },
      {
        "id": 2,
        "kode_tali": "TL-B01",
        "nama_grade": "Grade B",
        "harga_per_kg": 50000,
        "keterangan": "Daun kuning kecoklatan, kekeringan baik, aroma cukup tajam"
      },
      {
        "id": 3,
        "kode_tali": "TL-C01",
        "nama_grade": "Grade C",
        "harga_per_kg": 40000,
        "keterangan": "Daun campuran/bawah, kekeringan sedang, aroma standar"
      }
    ]
  }
  ```

#### 12. `POST /api/transaksi`
Menyimpan satu transaksi timbang lengkap (header + beberapa karung) dari **Desktop Langkah 2**.
- **Aturan Kritis Server**:
  - Client **tidak perlu** mengirim `potongan_kg`, `berat_bersih_kg`, atau `subtotal` (jika dikirim pun akan diabaikan dan ditimpa paksa di server).
  - Setiap baris wajib memiliki `berat_kotor_kg > 2` (jika `<= 2`, seluruh transaksi ditolak dengan `HTTP 400`).
  - Jika `harga_per_kg` dikosongkan dan `kode_tali` cocok dengan `master_grade`, server otomatis mengambil harga dari `master_grade`.
  - Opsional: tiap item dapat menyertakan objek `penilaian_mutu` (`c1_warna`..`c4_kerapian` skala `1..5`) agar hasil BA & SPK langsung tersimpan ke `penilaian_mutu_spk`.
- **Request Body**:
  ```json
  {
    "id_bandol": 1,
    "items": [
      {
        "kode_tali": "TL-A01",
        "harga_per_kg": 50000,
        "berat_kotor_kg": 122
      },
      {
        "kode_tali": "TL-A02",
        "harga_per_kg": 50000,
        "berat_kotor_kg": 122,
        "penilaian_mutu": {
          "c1_warna": 5,
          "c2_kekeringan": 4,
          "c3_aroma": 5,
          "c4_kerapian": 4
        }
      }
    ]
  }
  ```
- **Response `201 Created`**:
  ```json
  {
    "status": "success",
    "message": "Transaksi berhasil disimpan dengan potongan otomatis -2 kg per karung.",
    "data": {
      "id_transaksi": 13,
      "no_nota": "TBK-20261130-003",
      "nama_bandol": "Mas Beni",
      "total_kotor_kg": 244,
      "total_potongan_kg": 4,
      "total_bersih_kg": 240,
      "total_harga": 12000000
    }
  }
  ```
- **Response `400 Bad Request`** (misal `berat_kotor_kg: 2`):
  ```json
  {
    "status": "error",
    "message": "Berat kotor setiap karung harus lebih besar dari 2 kg agar berat bersih tidak nol atau minus.",
    "errors": {
      "items.0.berat_kotor_kg": [
        "Berat kotor setiap karung harus lebih besar dari 2 kg agar berat bersih tidak nol atau minus."
      ]
    }
  }
  ```

#### 13. `GET /api/transaksi/{id}/nota`
Mengambil rincian nota transaksi lengkap siap cetak ke printer termal (`ESC/POS`) atau pratinjau PDF/layar di Flutter.
- **Akses**: `ResolveApiUser`
- **Response `200 OK`**:
  ```json
  {
    "status": "success",
    "data": {
      "id_transaksi": 13,
      "no_nota": "TBK-20261130-003",
      "nama_gudang": "Gudang Tembakau Bapak Samsul",
      "tanggal_waktu": "2026-11-30 22:15:00",
      "tanggal_cetak": "30/11/2026 22:15 WIB",
      "petugas": {
        "id": 2,
        "nama": "Petugas Sortir",
        "shift": "Shift Pagi"
      },
      "bandol": {
        "id": 1,
        "barcode_id": "BND-0824",
        "nama_bandol": "Mas Beni",
        "no_hp": "081234567801",
        "asal_daerah": "Pamekasan"
      },
      "items": [
        {
          "no": 1,
          "id_detail": 20,
          "kode_tali": "TL-A01",
          "nama_grade": "Grade A",
          "harga_per_kg": 50000,
          "berat_kotor_kg": 122,
          "potongan_kg": 2,
          "berat_bersih_kg": 120,
          "subtotal": 6000000
        }
      ],
      "ringkasan": {
        "jumlah_karung": 1,
        "total_kotor_kg": 122,
        "total_potongan_kg": 2,
        "total_bersih_kg": 120,
        "total_harga": 6000000
      }
    }
  }
  ```

---

### D. Modul Business Analytics (BA), SPK Fuzzy-AHP, & Export Dataset

#### 14. `POST /api/ba/prediksi-mutu`
Menjalankan aturan *Decision Tree* berdasarkan atribut fisik daun tembakau. Mendukung input teks deskriptif (`warna`, `kekeringan`, `ketebalan`, `aroma`) maupun skor numerik `1..5` (`c1_warna`, `c2_kekeringan`, `c3_aroma`, `c4_kerapian`).
- **Request Body**:
  ```json
  {
    "warna": "kuning keemasan",
    "kekeringan": "kering merata",
    "ketebalan": "sedang",
    "aroma": "harum tajam",
    "id_transaksi_detail": null,
    "simpan": false
  }
  ```
- **Response `200 OK`**:
  ```json
  {
    "status": "success",
    "data": {
      "kelas_mutu": "Mutu Tinggi",
      "rekomendasi_grade": "Grade A",
      "confidence": 0.94,
      "atribut_ternormalisasi": {
        "warna": "tinggi",
        "kekeringan": "tinggi",
        "aroma": "tinggi",
        "ketebalan": "sedang"
      },
      "jalur_keputusan": [
        "Warna = Cerah / Kuning Keemasan (Tinggi)",
        "Kekeringan = Kering Merata (Tinggi)",
        "Aroma = Harum / Khas"
      ]
    }
  }
  ```

#### 15. `POST /api/spk/hitung-grade`
Menghitung nilai preferensi **Fuzzy-AHP** dari skor kriteria `C1–C4` (wajib integer `1` sampai `5`), lalu menghasilkan rekomendasi Grade A/B/C dan rentang acuan harga beli.
- **Request Body**:
  ```json
  {
    "c1_warna": 5,
    "c2_kekeringan": 4,
    "c3_aroma": 5,
    "c4_kerapian": 4,
    "id_transaksi_detail": null,
    "simpan": false
  }
  ```
- **Response `200 OK`**:
  ```json
  {
    "status": "success",
    "data": {
      "skor_fuzzy_ahp": 0.8743,
      "rekomendasi_grade": "Grade A",
      "rentang_harga_per_kg": {
        "min": 60000,
        "max": 70000,
        "acuan": 65000
      },
      "bobot_kriteria": {
        "c1": 0.35,
        "c2": 0.30,
        "c3": 0.20,
        "c4": 0.15
      }
    }
  }
  ```

#### 16. `GET /api/dataset/export`
Mengekspor gabungan data transaksi timbang dan penilaian mutu SPK/BA dalam format JSON atau file CSV siap unduh.
- **Query Params**: `format=json` (default) atau `format=csv`
- **Response `200 OK` (`?format=json`)**:
  ```json
  {
    "status": "success",
    "total_records": 19,
    "data": [
      {
        "no_nota": "TBK-20261130-001",
        "tanggal_waktu": "2026-11-30 08:15:00",
        "barcode_bandol": "BND-0824",
        "nama_bandol": "Mas Beni",
        "asal_daerah": "Pamekasan",
        "kode_tali": "TL-B01",
        "nama_grade": "Grade B",
        "harga_per_kg": 50000,
        "berat_kotor_kg": 122,
        "potongan_kg": 2,
        "berat_bersih_kg": 120,
        "subtotal": 6000000,
        "c1_warna": "4",
        "c2_kekeringan": "3",
        "c3_aroma": "4",
        "c4_kerapian": "3",
        "hasil_ba_mutu": "Mutu Sedang",
        "skor_fuzzy_ahp": 0.72,
        "rekomendasi_grade": "Grade B"
      }
    ]
  }
  ```
- **Response `200 OK` (`?format=csv`)**: File download `tembakauid_dataset_YYYYMMDD_HHMMSS.csv` (`Content-Type: text/csv; charset=UTF-8`, dilengkapi UTF-8 BOM untuk Excel).

---

## 6. Pemetaan Layar Flutter ke Endpoint & Contoh Integrasi Dio

### Pemetaan Cepat Layar Flutter
| Aplikasi Flutter | Layar | Endpoint yang Dipanggil |
| :--- | :--- | :--- |
| **Shared** | Halaman Login | `POST /api/auth/login` |
| **Desktop Petugas** | Beranda Awal | `GET /api/beranda` |
| **Desktop Petugas** | Langkah 1 (Identifikasi & Scan) | `GET /api/bandol?q=...`, `GET /api/bandol/scan/{barcode_id}`, `POST /api/bandol` |
| **Desktop Petugas** | Langkah 2 (Tabel Timbang & Sortir) | `GET /api/master-grade`, `POST /api/ba/prediksi-mutu`, `POST /api/spk/hitung-grade`, `POST /api/transaksi` |
| **Desktop Petugas** | Modal / Printer Nota | `GET /api/transaksi/{id}/nota` |
| **Desktop Petugas** | Rekap Hari Ini | `GET /api/rekap-harian?tanggal=...` |
| **Mobile Pemilik** | Home Dashboard & Chart | `GET /api/beranda` |
| **Mobile Pemilik** | Rekap Hari Ini | `GET /api/rekap-harian` |
| **Mobile Pemilik** | Laporan HPP & Distribusi Grade | `GET /api/bi/hpp-tren` |
| **Mobile Pemilik** | Tab Profil & SaaS + Logout | `GET /api/profil-saas`, `POST /api/auth/logout` |

### Contoh Setup Client `Dio` di Flutter
```dart
import 'package:dio/dio.dart';

class ApiClient {
  final Dio dio;

  ApiClient({required String baseUrl, String? Function()? getToken})
      : dio = Dio(BaseOptions(
          baseUrl: baseUrl, // mis: http://10.0.2.2:8000/api atau http://127.0.0.1:8000/api
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
        )) {
    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        final token = getToken?.call();
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
    ));
  }
}
```

### Contoh Uji Cepat Endpoint via PowerShell
```powershell
# 1. Login untuk mendapatkan Bearer Token
$login = Invoke-RestMethod -Uri "http://127.0.0.1:8000/api/auth/login" -Method Post `
  -ContentType "application/json" `
  -Body '{"username":"petugas","password":"password123"}'
$headers = @{ Authorization = "Bearer $($login.data.token)"; Accept = "application/json" }

# 2. Ambil Beranda & Simpan Transaksi Timbang
Invoke-RestMethod -Uri "http://127.0.0.1:8000/api/beranda" -Headers $headers
Invoke-RestMethod -Uri "http://127.0.0.1:8000/api/transaksi" -Method Post -Headers $headers `
  -ContentType "application/json" `
  -Body '{"id_bandol":1,"items":[{"kode_tali":"TL-A01","harga_per_kg":70000,"berat_kotor_kg":52}]}'
```
