# Log Eksekusi Pengembangan Backend TembakauID

**Tanggal Eksekusi:** 30 November 2026 (WIB / Asia/Jakarta)  
**Stack Terpasang:** PHP 8.2.30, Composer 2.8.10, Laravel v12.12.2 (`laravel/framework` v12.74.0), Laravel Sanctum v4.5.0  
**Lokasi Proyek Backend:** `d:\TEMBAKAUID\backend`

---

## Ringkasan Progres Eksekusi (Log Aktivitas)

| No | Tahap | Detail Pekerjaan | Status |
| :--- | :--- | :--- | :--- |
| **1** | **Inspeksi Environment** | Memeriksa runtime lokal (`PHP 8.2.30`, `Composer 2.8.10`, ekstensi `pdo_mysql`, `pdo_sqlite`, `intl`, `bcmath`). Menyiapkan dukungan database SQLite siap pakai untuk pengembangan lokal instan sekaligus skrip SQL & template `.env.mysql.example` untuk MySQL Laragon (`tembakauid`). | Selesai |
| **2** | **Inisialisasi Laravel & API** | Membuat proyek Laravel di `backend/`, menginstal `laravel/sanctum` via `php artisan install:api`, memublikasikan `config/cors.php` (`paths: api/*`, `allowed_origins: *`), mengatur zona waktu ke `Asia/Jakarta` (`+07:00`) di `config/app.php` dan `config/database.php`, serta memaksa respons JSON untuk semua rute `/api/*` pada `bootstrap/app.php`. | Selesai |
| **3** | **Konfigurasi Domain** | Membuat `config/tembakau.php` berisi konstanta server-side `potongan_per_karung_kg = 2.00`, `berat_kotor_minimum_kg = 2.00`, prefix nota `TBK`, kontrol `api_require_auth` / `dev_role_switch`, serta bobot & rentang harga SPK Fuzzy-AHP. | Selesai |
| **4** | **Skema 7 Tabel & Model** | Membuat migrasi Laravel untuk 7 tabel inti sesuai spesifikasi (`users`, `mitra_bandol`, `master_grade`, `transaksi`, `transaksi_detail`, `penilaian_mutu_spk`, `langganan_saas`), membuat skrip DDL MySQL siap impor (`database/sql/tembakauid_schema.sql`), serta 7 model Eloquent dengan casting tipe numerik presisi untuk kompatibilitas Flutter/Dart. | Selesai |
| **5** | **Seeder Data Dummy Awal** | Mengimplementasikan `DatabaseSeeder.php` berisi 2 akun (`samsul` / `pemilik` dan `petugas` / `petugas`, password `password123`), 3 master grade (`TL-A01`, `TL-B01`, `TL-C01`), 3 mitra bandol (`BND-0824 Mas Beni`, `BND-0825 Pak Mat`, `BND-0826 Haji Mansur`), 1 paket SaaS (`Premium Enterprise`), dan 12 transaksi tersebar dalam 7 hari terakhir (dengan H-5 dikosongkan untuk uji *zero-fill*). | Selesai |
| **6** | **Sprint 1 — BI Beranda** | Membangun `BiAnalyticsService` dan `BerandaController` (`GET /api/beranda`) dengan `COALESCE(..., 0)`, agregasi tonase, bandol unik, estimasi HPP, dan array 7 hari kalender zero-filled berlabel hari Indonesia (`Sen`–`Min`). | Selesai |
| **7** | **Sprint 2 — Pos Timbang** | Membangun `BandolController` (`GET /api/bandol`, `GET /api/bandol/scan/{barcode_id}`, `POST /api/bandol`), `MasterGradeController` (`GET /api/master-grade`), `StoreTransaksiRequest` (menolak `berat_kotor_kg <= 2` dengan **HTTP 400 Bad Request**), `TransaksiService` (kunci server `-2 kg`, DB transaction ACID, auto-nota `TBK-YYYYMMDD-XXX`), dan `TransaksiController` (`POST /api/transaksi`, `GET /api/transaksi/{id}/nota`). | Selesai |
| **8** | **Sprint 3 — Monitoring & Auth** | Membangun `RekapController` (`GET /api/rekap-harian`, `GET /api/bi/hpp-tren`), `ProfilSaasController` (`GET /api/profil-saas`), `AuthController` (`POST /api/auth/login`, `POST /api/auth/logout`, `GET /api/auth/me`), serta middleware `ResolveApiUser` (mendukung Bearer Sanctum, pemisahan akses `petugas` vs `pemilik`, serta opsi `?role=` / `X-Dev-Role` selama pengembangan). | Selesai |
| **9** | **Sprint 4 — BA, SPK, & Export** | Membangun `SpkDecisionService` dan `IntelligenceController` untuk `POST /api/ba/prediksi-mutu` (Decision Tree), `POST /api/spk/hitung-grade` (Fuzzy-AHP dengan bobot `C1=0.35, C2=0.30, C3=0.20, C4=0.15`), dan `GET /api/dataset/export` (format JSON & CSV ber-BOM UTF-8). | Selesai |
| **10** | **Pengujian & Code Style** | Menulis 16 skenario pengujian (`Unit` + `Feature` tests) mencakup validasi potongan `-2 kg`, penolakan HTTP 400 untuk berat `<= 2`, rollback ACID, zero-fill BI kosong, login/logout Sanctum, pemisahan role `403`, Decision Tree, Fuzzy-AHP, dan export CSV. Semua **16 test (121 assertions)** lulus dan `./vendor/bin/pint --test` **passed**. | Selesai |
| **11** | **Switch Konfigurasi ke MySQL** | Mengubah `backend/.env` ke koneksi `mysql` (`DB_HOST=127.0.0.1`, `DB_PORT=3306`, `DB_DATABASE=tembakauid`, `DB_USERNAME=root`, `DB_TIMEZONE=+07:00`) dan menambahkan `lockForUpdate()` pada generator `no_nota` untuk keamanan konkurensi InnoDB MySQL. | Selesai |
| **12** | **Dokumentasi API Lengkap & Refinement** | Menyempurnakan penyimpanan evaluasi standalone (`simpan: true`) pada `IntelligenceController.php` agar tidak menimpa baris `null`, menyusun `API_DOCUMENTATION.md` lengkap untuk integrasi Flutter, dan memverifikasi ulang `pint --test` serta 16 unit/feature test (121 assertions). | Selesai |

---

## Catatan Temuan & Perbaikan Selama Eksekusi

1. **Sanctum Guard Caching pada Multi-Request Test (`ResolveApiUser.php`)**:  
   Saat pengujian berganti token dalam satu proses (`RequestGuard` menyimpan `$this->user`), token baru sempat tidak dievaluasi ulang. Diperbaiki dengan memanggil `forgetUser()` dan `setRequest($request)` pada guard `sanctum` ketika header Bearer token dikirimkan.
2. **Standar HTTP Status Validasi Berat (`StoreTransaksiRequest.php`)**:  
   Default Laravel mengembalikan HTTP `422` untuk validasi. Sesuai aturan bisnis pada dokumen teknis (Aturan #2 halaman 8), `failedValidation()` di-override agar mengembalikan **HTTP 400 Bad Request** dengan payload `{ status: "error", message: "..." }`.
3. **Presisi Floating-Point PHPUnit (`SpkDecisionServiceTest.php`)**:  
   Penjumlahan float `0.35 + 0.30 + 0.20 + 0.15` di IEEE-754 menghasilkan `0.9999999999999999`; asersi diubah ke `assertEqualsWithDelta(1.0, ..., 0.0001)`.

---

## Daftar Endpoint Aktif (`routes/api.php`)

| Metode | Endpoint | Middleware / Akses | Keterangan |
| :--- | :--- | :--- | :--- |
| `POST` | `/api/auth/login` | Publik | Login username & password, kembalikan Bearer Token |
| `POST` | `/api/auth/logout` | `auth:sanctum` | Cabut token sesi aktif |
| `GET` | `/api/auth/me` | `ResolveApiUser` | Profil pengguna aktif |
| `GET` | `/api/beranda` | `ResolveApiUser` | KPI hari ini + grafik 7 hari zero-filled |
| `GET` | `/api/bandol` | `ResolveApiUser` | Daftar bandol + pencarian `?q=` |
| `GET` | `/api/bandol/scan/{barcode_id}` | `ResolveApiUser` | Cari 1 bandol via barcode |
| `POST` | `/api/bandol` | `ResolveApiUser` | Tambah mitra bandol (auto-generate `BND-XXXX`) |
| `GET` | `/api/master-grade` | `ResolveApiUser` | Daftar kode tali & harga baku |
| `POST` | `/api/transaksi` | `ResolveApiUser` | Simpan transaksi timbang (kunci `-2 kg`, ACID) |
| `GET` | `/api/transaksi/{id}/nota` | `ResolveApiUser` | Detail nota siap cetak termal/Flutter |
| `GET` | `/api/rekap-harian` | `ResolveApiUser` | Rekap per bandol (`?tanggal=YYYY-MM-DD`) |
| `GET` | `/api/bi/hpp-tren` | `ResolveApiUser:pemilik` | Rata-rata HPP & distribusi Grade (Khusus Pemilik) |
| `GET` | `/api/profil-saas` | `ResolveApiUser:pemilik` | Status paket SaaS & kuota cloud (Khusus Pemilik) |
| `POST` | `/api/ba/prediksi-mutu` | `ResolveApiUser` | Prediksi mutu daun (*Decision Tree*) |
| `POST` | `/api/spk/hitung-grade` | `ResolveApiUser` | Perhitungan *Fuzzy-AHP* C1–C4 |
| `GET` | `/api/dataset/export` | `ResolveApiUser` | Ekspor dataset bersih (`?format=json` / `csv`) |

---

## Panduan Menjalankan Backend dengan MySQL (Laragon / XAMPP)

Saat ini file `backend/.env` sudah diarahkan ke **MySQL** (`DB_DATABASE=tembakauid`). Karena layanan MySQL di port `3306` terdeteksi belum menyala saat sesi berlangsung, lakukan langkah berikut sebelum menjalankan `php artisan serve`:

1. **Nyalakan MySQL** melalui **Laragon** (klik *Start All* / *Start MySQL*).
2. **Buat database `tembakauid`** (lewat HeidiSQL / phpMyAdmin / Terminal MySQL: `CREATE DATABASE tembakauid;`).
3. **Jalankan migrasi & seeder** langsung dari Laravel (otomatis membuat 7 tabel inti + tabel Sanctum/Session/Cache):
   ```powershell
   cd d:\TEMBAKAUID\backend
   php artisan migrate --seed
   ```
4. **Jalankan server API**:
   ```powershell
   php artisan serve --host=0.0.0.0 --port=8000
   ```
Server dapat diakses dari Flutter Web/Desktop via `http://127.0.0.1:8000/api` atau dari Emulator Android via `http://10.0.2.2:8000/api`.

### 3. Akun Uji Awal
| Peran | Username | Password |
| :--- | :--- | :--- |
| Pemilik Gudang | `samsul` | `password123` |
| Petugas Sortir | `petugas` | `password123` |
