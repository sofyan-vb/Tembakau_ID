# Planning & Roadmap Pengembangan Masa Mendatang — TembakauID

Dokumen ini mencatat arsitektur saat ini serta rencana pengembangan lanjutan (*future roadmap*) untuk menyempurnakan integrasi **Backend Laravel** dengan **Frontend Flutter (Desktop & Mobile)** menuju sistem produksi B2B SaaS.

---

## 1. Status Fondasi MVP Saat Ini (Selesai)

Seluruh kontrak API inti pada dokumen spesifikasi Kelompok 5 (UIM) telah selesai diimplementasikan di `d:\TEMBAKAUID\backend`:
- **Pilar Autentikasi & SaaS**: Login/Logout berbasis Sanctum Token, pemisahan role `petugas` vs `pemilik`, dev role switcher (`?role=`), dan kalkulasi pemakaian kuota cloud.
- **Pilar e-Business (Pos Timbang)**: CRUD & scan barcode mitra bandol, master grade tali, penguncian potongan server-side `-2 kg`, validasi berat minimum (`HTTP 400`), transaksi ACID, dan endpoint nota cetak.
- **Pilar Business Intelligence (BI)**: KPI harian aman dari `NULL`, grafik tren 7 hari dengan *zero-filling*, rekap harian per bandol, serta analisis HPP & distribusi grade.
- **Pilar BA & SPK**: Klasifikasi mutu fisik (*Decision Tree*), penilaian bobot *Fuzzy-AHP*, dan ekspor dataset bersih (JSON & CSV).

---

## 2. Roadmap Pengembangan Masa Mendatang

### Fase 1: Integrasi Frontend Flutter (Desktop & Mobile)
*Fokus: Menghubungkan antarmuka Flutter dengan REST API Laravel yang sudah siap.*

1. **Layer Jaringan Flutter (`Dio` / `http`)**:
   - Buat `ApiClient` terpusat dengan interceptor otomatis menyisipkan header `Authorization: Bearer <token>` dan `Accept: application/json`.
   - Buat *Response Wrapper* & *Dart Model* (`fromJson`) yang dipetakan langsung ke payload API (`BerandaData`, `MitraBandol`, `MasterGrade`, `TransaksiResponse`, `NotaTransaksi`, `RekapBandol`, `SpkResult`).
2. **Integrasi Perangkat Keras Gudang (Flutter Desktop)**:
   - **Barcode Scanner USB**: Mode *keyboard wedge* pada layar Langkah 1 (memanggil `GET /api/bandol/scan/{barcode_id}`) dan Langkah 2 (memetakan `kode_tali`).
   - **Thermal Printer (`ESC/POS`)**: Memanfaatkan respons terstruktur dari `GET /api/transaksi/{id}/nota` untuk mencetak struk fisik 58mm/80mm.
3. **Mode Offline-First (Ketahanan Sinyal Gudang)**:
   - Simpan data master (`mitra_bandol`, `master_grade`) ke cache lokal Flutter (`Hive`/`Drift`/`SQLite`).
   - Buat antrean transaksi tertunda jika koneksi internet terputus, lalu sinkronkan ke `POST /api/transaksi` ketika online kembali (tambahkan field `client_tx_uuid` untuk *idempotency key* di Laravel agar tidak terjadi duplikasi nota).

---

### Fase 2: Penguatan Produksi & Arsitektur Multi-Tenant SaaS
*Fokus: Menyiapkan sistem agar satu server Laravel dapat melayani banyak gudang tembakau sekaligus.*

1. **Aktivasi Keamanan Ketat**:
   - Set `API_REQUIRE_AUTH=true` dan `DEV_ROLE_SWITCH=false` di `.env` produksi.
   - Terapkan `throttle` (rate limiting) pada endpoint `/api/auth/login` untuk mencegah serangan *brute force*.
   - Tambahkan endpoint manajemen pengguna (`CRUD petugas` oleh `pemilik`) serta reset password.
2. **Isolasi Data Multi-Tenant (`id_gudang` / `tenant_id`)**:
   - Saat ini tabel `langganan_saas` hanya 1 baris untuk 1 gudang MVP.
   - Untuk komersialisasi B2B SaaS, tambahkan `id_gudang` (FK ke `langganan_saas`) pada tabel `users`, `mitra_bandol`, `master_grade`, dan `transaksi`, lalu terapkan **Global Scope / Tenant Middleware** di Laravel.
3. **Penegakan Kuota & Audit Trail**:
   - Buat middleware `CheckSaasQuota` pada `POST /api/transaksi` untuk memblokir/memberi peringatan jika `status_aktif = false`, masa berlaku habis, atau jumlah baris mencapai `kuota_baris_maks`.
   - Tambahkan tabel `audit_logs` untuk mencatat histori perubahan harga di `master_grade`, pembatalan nota (*void*), dan aktivitas login.

---

### Fase 3: Peningkatan Akurasi AI/ML & Integrasi IoT Timbangan
*Fokus: Mengoptimalkan kecerdasan bisnis dan mempercepat proses pos timbang.*

1. **Kalibrasi Ulang Decision Tree & Fuzzy-AHP Berbasis Data Nyata**:
   - Gunakan `GET /api/dataset/export?format=csv` setelah terkumpul ratusan transaksi aktual gudang.
   - Latih dan validasi model *Decision Tree* di Python (`scikit-learn`) atau *Fuzzy-AHP* berdasarkan histori keputusan penyortiran nyata, lalu perbarui aturan pada `SpkDecisionService` (atau jalankan microservice Python FastAPI jika menggunakan model dinamis).
2. **Integrasi Timbangan Digital Otomatis (Serial/RS-232/Bluetooth)**:
   - Hubungkan Flutter Desktop langsung ke port Serial timbangan digital agar kolom `berat_kotor_kg` terisi otomatis (*real-time stream*), meminimalkan salah ketik operator.
3. **Fitur Operasional Lanjutan**:
   - **Nota Void / Koreksi**: Tambahkan kolom `status_nota` (`SELESAI` / `DIBATALKAN`) + `alasan_batal` pada tabel `transaksi` agar pembatalan tidak menghapus jejak audit.
   - **Laporan Eksekutif PDF/Excel & Notifikasi WhatsApp**: Integrasikan Queue Worker Laravel untuk generate laporan bulanan dan mengirim salinan nota digital ke WhatsApp `no_hp` mitra bandol.

---

### Fase 4: Deployment, CI/CD, & Pemeliharaan
1. **Pipeline CI/CD (GitHub Actions)**:
   - Otomatis jalankan `./vendor/bin/pint --test` dan `php artisan test` pada setiap *Pull Request*.
2. **Infrastruktur Deployment**:
   - Gunakan Nginx + PHP-FPM 8.2+ dengan SSL/TLS (HTTPS wajib untuk komunikasi aman Flutter Mobile).
   - Gunakan Laravel Scheduler (`cron`) + backup database MySQL otomatis setiap pukul 00:05 WIB setelah pergantian hari operasional.
   - Pantau error & performa query BI menggunakan Laravel Telescope (staging) atau Sentry/Pulse (produksi).
