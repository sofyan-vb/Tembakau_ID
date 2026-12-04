# tembakau-id

Backend REST API & dokumentasi teknis untuk sistem **TembakauID (Traseabilitas Rantai Pasok Tembakau B2B SaaS)** menggunakan **Laravel 12 + Sanctum + MySQL**, disiapkan untuk integrasi **Frontend Flutter (Desktop & Mobile)**.

## Struktur Repositori

- `backend/` — Proyek Laravel 12 REST API (sudah termasuk `backend/.env` untuk setup lokal MySQL).
- `tembakauid.sql` — Ekspor basis data MySQL `tembakauid`.
- `API_DOCUMENTATION.md` — Dokumentasi lengkap kontrak endpoint REST API & panduan integrasi Flutter (`Dio`).
- `Dokumentasi_Backend_TembakauID.pdf` — Versi PDF gabungan dokumentasi API, log pengembangan, dan roadmap.
- `DEVELOPMENT_LOG.md` — Catatan log eksekusi pengembangan backend.
- `PLANNING_ROADMAP.md` — Alur arsitektur & rencana pengembangan masa mendatang.

## Menjalankan Backend Secara Lokal

1. Pastikan MySQL berjalan dan buat database `tembakauid` (atau impor `tembakauid.sql`).
2. Masuk ke folder `backend` dan pasang dependensi PHP:
   ```powershell
   cd backend
   composer install
   php artisan migrate --seed
   ```
3. Jalankan server API:
   ```powershell
   php artisan serve --host=0.0.0.0 --port=8000
   ```
4. Jalankan pengujian otomatis:
   ```powershell
   php artisan test
   ```
"# Tembakau_ID" 
