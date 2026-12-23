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

---

# Dokumentasi Frontend (`frontend/` — Flutter)

Aplikasi client **TembakauID** dibangun menggunakan **Flutter (Dart `^3.13.7`)** untuk Android, Web, dan Desktop yang terhubung ke REST API Laravel (default terhubung ke deployment produksi Railway `https://tembakauid-api-production.up.railway.app/api`).

## 1. Alur Kerja Aplikasi Frontend (Application Flow)

### A. Alur Startup, Autentikasi, dan Role Routing
Saat aplikasi dijalankan, titik masuk `main()` memanggil `TembakauIdApp`, menginisialisasi `AuthProvider.initialize()`, lalu `_RootGate` menentukan halaman aktif secara reaktif:


```mermaid
flowchart TD
    A["main() -> TembakauIdApp"] --> B["AuthProvider.initialize()"]
    B --> C{"_isInitialized?"}
    C -- "Belum" --> D["SplashScreen"]
    B --> E["Baca SharedPreferences: baseUrl & token"]
    E --> F{"Token ada?"}
    F -- "Ya" --> G["GET /api/auth/me + syncServerTime()"]
    G -- "Sukses" --> H["Masuk sesi user"]
    G -- "Gagal / 401" --> I["Hapus token -> LoginScreen"]
    F -- "Tidak" --> I
    H --> J{"Cek Role User"}
    J -- "admin" --> K["AdminShell"]
    J -- "pemilik" --> L["PemilikShell"]
    J -- "petugas" --> M["PetugasShell"]
```

1. **Splash & Validasi Sesi:** Selama `AuthProvider.isInitialized` masih `false`, `SplashScreen` menampilkan logo TembakauID sambil membaca konfigurasi URL server (`tembakauid_base_url`), token Sanctum (`tembakauid_token`), dan riwayat nota terakhir (`tembakauid_recent_notas`) dari `SharedPreferences`.
2. **Sinkronisasi Waktu Server:** `AuthProvider.syncServerTime()` memanggil endpoint status (`/api/`) untuk mengambil `server_time` dan menghitung selisih jam perangkat terhadap WIB (`_serverUtcOffset`) agar jam berjalan (`LiveClockBadge`) dan rekap tetap selaras dengan waktu server.
3. **Login & Pengaturan URL Server:** Pada `LoginScreen`, pengguna bisa masuk dengan username/password atau menekan **Ubah** pada bar `API:` untuk memilih server (**Cloud Railway (Online)**, Wi-Fi LAN, Hotspot, USB/Localhost, atau Emulator) yang otomatis dinormalisasi oleh `ApiClient._normalizeBaseUrl`.
4. **Proteksi Sesi (`401`):** Interceptor `Dio` di `ApiClient` otomatis menyisipkan header `Authorization: Bearer <token>` pada setiap request, dan otomatis memanggil `_handleUnauthorized` untuk menghapus token lalu mengarahkan kembali ke `LoginScreen` apabila token kedaluwarsa (`HTTP 401`).

### B. Alur Navigasi Peran (Role-Based Shells)
Setiap shell menggunakan pola responsif: `NavigationBar` di bawah untuk layar ponsel (`width < 840`) dan `NavigationRail` di samping untuk layar lebar/tablet/desktop (`width >= 840`), dilengkapi ikon profil kanan atas (`AppBarProfileAction` -> `ProfileDetailPopup`):
- **Admin (`AdminShell`):** Ringkasan Sistem (`AdminOverviewPage`) -> Manajemen Akun & Foto Profil (`AdminUsersPage`) -> Pengaturan SaaS & Harga Master Grade (`AdminSettingsPage`) -> Profil Akun (`AccountProfilePage`).
- **Pemilik Gudang (`PemilikShell`):** Home BI & Grafik 7 Hari (`PemilikHomePage`) -> Rekap Transaksi Harian (`PemilikRekapPage`) -> Tren HPP & Komposisi Grade (`PemilikHppPage`) -> Profil, Kuota SaaS & Ekspor Dataset (`PemilikProfilPage`).
- **Petugas Sortir (`PetugasShell`):** Beranda Ringkasan & Grafik (`PetugasBerandaPage`) -> Pos Timbang 3 Langkah (`PosTimbangPage`) -> Rekap Harian, Nota & Ekspor (`RekapExportPage`) -> Profil Akun (`AccountProfilePage`).

### C. Alur Inti Pos Timbang 3 Langkah (`PosTimbangPage`)
1. **Langkah 1 — Identifikasi Mitra Bandol:**
   - Petugas dapat mengetik kode barcode di kolom `Barcode ID Mitra Bandol` (mendukung scanner USB), menekan ikon kamera (`Icons.camera_alt_rounded`) untuk membuka kamera pemindai barcode/QR (`BarcodeCameraScannerPage`), memilih langsung dari daftar mitra bandol (`GET /api/bandol`), atau mendaftarkan mitra baru (`TambahBandolDialog` -> `POST /api/bandol`).
   - Hasil scan kamera otomatis mengisi kolom input dan memanggil `GET /api/bandol/scan/{barcode_id}`.
2. **Langkah 2 — Input Penimbangan & Evaluasi Mutu AI (BA & SPK):**
   - Petugas menambahkan satu atau beberapa baris karung, memilih kode tali (`MasterGrade`), serta mengisi berat kotor (`> 2 kg`).
   - UI menghitung pratinjau berat bersih (`berat_kotor - 2 kg` dari `AppConfig.potonganPerKarungKg`) dan subtotal secara langsung (perhitungan final tetap dikunci server saat simpan).
   - Opsional: petugas dapat membuka `SpkBaDialog` untuk menilai 4 kriteria daun (`c1_warna`, `c2_kekeringan`, `c3_aroma`, `c4_kerapian` atau deskripsi teks) yang memanggil `POST /api/ba/prediksi-mutu` (Decision Tree) dan `POST /api/spk/hitung-grade` (Fuzzy-AHP) secara paralel (`Future.wait`), lalu menerapkan grade/harga rekomendasi ke baris karung.
3. **Langkah 3 — Tinjau & Simpan Transaksi:**
   - Mengirim payload ke `POST /api/transaksi`, menyimpan ringkasan nota lokal (`recordRecentNota`), memanggil `notifyDataChanged()` (`dataVersion++`) agar tab Beranda/Rekap/HPP otomatis memuat ulang data terbaru, serta membuka pratinjau/cetak PDF nota (`NotaPreviewDialog`).

---

## 2. Struktur Folder & Kode Frontend (`frontend/`)

Arsitektur frontend menerapkan pemisahan lapis **UI (`screens` & `widgets`) -> State (`providers`) -> Data/API (`services` & `core/network`) -> Models (`models`)**:

```text
frontend/
├── assets/images/
│   └── logo_tembakauid.png            # Logo aplikasi TembakauID
├── android/app/src/main/
│   └── AndroidManifest.xml            # Izin INTERNET & CAMERA untuk scan barcode
├── lib/
│   ├── main.dart                      # Entrypoint aplikasi (runApp TembakauIdApp)
│   ├── app.dart                       # Root MaterialApp, ChangeNotifierProvider & _RootGate
│   ├── core/
│   │   ├── config/app_config.dart     # Konstanta URL server (Railway & lokal) serta konstanta tara (-2 kg)
│   │   ├── network/
│   │   │   ├── api_client.dart        # Konfigurasi Dio, Bearer interceptor, normalisasi URL, & parseError
│   │   │   └── api_endpoints.dart     # Daftar seluruh path endpoint REST API Laravel
│   │   ├── theme/app_theme.dart       # Palet warna (hijau tembakau & amber) serta ThemeData Material 3
│   │   └── utils/formatters.dart      # Formatter Rupiah, berat kg, konversi WIB, dan safe type casting
│   ├── models/                        # Kelas model JSON immutable (fromJson/toJson)
│   │   ├── user_model.dart            # UserModel & AuthLoginResponse
│   │   ├── admin_model.dart           # AdminOverviewData, AdminRingkasanSistem, AdminUserItem
│   │   ├── beranda_model.dart         # BerandaData, KPI harian, grafik 7 hari
│   │   ├── master_grade_model.dart    # MasterGrade (kode tali, grade, harga/kg)
│   │   ├── mitra_bandol_model.dart    # MitraBandol (barcode_id, nama, daerah)
│   │   ├── transaksi_model.dart       # KarungDraftItem, PenilaianMutuInput, TransaksiResponse, NotaTransaksi
│   │   ├── rekap_model.dart           # RekapHarianResponse & HppTrenData
│   │   ├── spk_model.dart             # BaPrediksiResult & FuzzyAhpResult
│   │   ├── dataset_model.dart         # DatasetExportResponse
│   │   └── profil_saas_model.dart     # ProfilSaasData & LayananSaasInfo
│   ├── providers/
│   │   └── auth_provider.dart         # Pusat state autentikasi, URL API, jam server WIB, & trigger refresh (dataVersion)
│   ├── services/                      # Lapis komunikasi HTTP ke API (dibungkus ApiClient.parseError)
│   │   ├── auth_service.dart          # Login, /me, logout, upload foto profil
│   │   ├── beranda_service.dart       # Data beranda KPI & grafik 7 hari
│   │   ├── pos_timbang_service.dart   # Bandol, scan barcode, master grade, transaksi, nota, hapus transaksi
│   │   ├── monitoring_service.dart    # Rekap harian, tren HPP, profil SaaS
│   │   ├── intelligence_service.dart  # Prediksi mutu BA, hitung grade SPK Fuzzy-AHP, ekspor JSON/CSV
│   │   └── admin_service.dart         # Ringkasan admin, CRUD user, update SaaS & master grade
│   └── ui/
│       ├── screens/
│       │   ├── splash_screen.dart     # Layar awal saat memeriksa sesi tersimpan
│       │   ├── login_screen.dart      # Form login & dialog pengaturan URL Server API
│       │   ├── admin/                 # AdminShell, AdminOverviewPage, AdminUsersPage, AdminSettingsPage
│       │   ├── pemilik/               # PemilikShell, PemilikHomePage, PemilikHppPage, PemilikRekapPage, PemilikProfilPage
│       │   └── petugas/               # PetugasShell, PetugasBerandaPage, PosTimbangPage, RekapExportPage
│       └── widgets/                   # 18 komponen reusable
│           ├── barcode_camera_scanner_page.dart # Pemindai barcode/QR kamera (mobile_scanner)
│           ├── photo_crop_dialog.dart           # Pemotong foto profil sebelum upload (image_picker & image)
│           ├── spk_ba_dialog.dart               # Evaluasi mutu BA Decision Tree & SPK Fuzzy-AHP
│           ├── nota_preview_dialog.dart         # Pratinjau & cetak/bagikan PDF nota (pdf & printing)
│           ├── seven_day_chart.dart             # Grafik batang 7 hari responsif (fl_chart)
│           ├── app_toast.dart                   # Dialog notifikasi sukses/peringatan/error beranimasi
│           ├── account_profile_page.dart, app_bar_profile_action.dart, profile_detail_popup.dart
│           ├── dashboard_hero_layout.dart, kpi_card.dart, live_clock_badge.dart, logout_confirm_dialog.dart
│           └── dataset_export_helper.dart, rekap_transaksi_list.dart, status_banner.dart, tambah_bandol_dialog.dart, user_avatar_widget.dart
└── test/
    └── widget_test.dart               # 20 unit & widget tests (model, layout 360px, scan kamera, toast, server config)
```

### Dependensi Utama (`pubspec.yaml`)
- **Networking & State:** `dio` (`^5.11.1`), `provider` (`^6.1.5+1`), `shared_preferences` (`^2.5.6`)
- **UI, Grafik & Format:** `fl_chart` (`^1.3.2`), `intl` (`^0.20.3`), `cupertino_icons`
- **Kamera, Gambar & Dokumen:** `mobile_scanner` (`^7.5.0`), `image_picker` (`^1.1.2`), `image` (`^4.3.0`), `pdf` (`^3.13.1`), `printing` (`^5.15.1`), `path_provider` (`^2.1.6`)

---

## 3. Proses Pengerjaan Bagian Frontend (Workflow Pengembangan)

1. **Inisialisasi Tema & Fondasi Core:** Menentukan `AppTheme` (hijau tua `#1B4D3E` & krem `#F6F7F4`), `AppConfig` (konstanta URL serta aturan pratinjau `-2 kg`), dan `AppFormatters` (Rupiah `id_ID`, satuan kg, zona waktu WIB).
2. **Membangun Network Layer & Kontrak Endpoint:** Menyiapkan `ApiEndpoints` agar selaras dengan backend Laravel serta `ApiClient` berbasis `Dio` (header `Accept: application/json`, sisipan `Bearer` token otomatis, penanganan `401`, normalisasi trailing `/` & `/api`, serta konversi error ke `ApiException`).
3. **Pemodelan Data & Service Layer:** Membuat 10 file model (`fromJson` dengan parser aman `AppFormatters.toDouble` / `toInt` untuk menghindari error tipe angka `int` vs `double` dari JSON) dan 6 file service sesuai domain API.
4. **State Management Global (`AuthProvider`):** Mengelola persistensi token & URL server di `SharedPreferences`, inisialisasi sesi `/auth/me`, sinkronisasi jam server (`syncServerTime`), serta mekanisme `dataVersion` untuk menyegarkan dashboard secara otomatis ketika ada transaksi atau perubahan data.
5. **Implementasi Antarmuka Berbasis Peran & Komponen Bersama:**
   - Memisahkan pengalaman `AdminShell`, `PemilikShell`, dan `PetugasShell` dalam tata letak responsif ponsel & desktop.
   - Membangun widget modular (`DashboardHeroLayout`, `SevenDayChart`, `LiveClockBadge`, `AppToast`, `NotaPreviewDialog`, `SpkBaDialog`, `PhotoCropDialog`, `BarcodeCameraScannerPage`) agar tidak ada duplikasi UI dan tetap aman dari overflow pada layar sempit `360px`.
6. **Integrasi Perangkat & Deployment Cloud:** Menghubungkan `mobile_scanner` di Pos Timbang dengan fallback desktop, `image_picker` + `image` untuk crop foto profil, `pdf` + `printing` untuk nota transaksi, dan mengarahkan default `AppConfig.defaultBaseUrl` ke API produksi Railway (`https://tembakauid-api-production.up.railway.app/api`).
7. **Verifikasi Kode & Pengujian Otomatis:** Menjalankan `flutter analyze` hingga `No issues found!` serta `flutter test` (`20` unit & widget tests menggunakan mock `Dio` interceptor dan `SharedPreferences.setMockInitialValues`).

---

## 4. Daftar Pertanyaan untuk Presentasi Frontend & Panduan Jawabannya

1. **Mengapa arsitektur frontend dibagi menjadi `models`, `services`, `providers`, dan `ui`? Tidak langsung panggil `Dio` di dalam widget?**
   > Pemisahan lapis (*separation of concerns*) membuat kode UI tetap fokus pada tampilan dan tidak berulang. Jika ada perubahan struktur JSON atau endpoint di backend, cukup ubah di `models/`, `api_endpoints.dart`, atau `services/` tanpa membongkar kode halaman di `ui/screens/`.

2. **Mengapa menggunakan `Provider` (`AuthProvider`) untuk state management?**
   > Skala aplikasi membutuhkan satu pusat sesi autentikasi (`_token`, `_currentUser`), konfigurasi URL server (`_baseUrl`), dan sinyal pembaruan data global (`dataVersion`). `ChangeNotifierProvider` + `context.watch` / `context.read` cukup ringan, resmi didukung ekosistem Flutter, dan tidak menambah *boilerplate* berlebihan.

3. **Bagaimana halaman Beranda, Rekap, dan HPP tahu kalau ada transaksi baru atau transaksi yang baru dihapus?**
   > `AuthProvider` menyimpan counter `dataVersion`. Setiap kali `PosTimbangPage` berhasil menyimpan transaksi atau ada perubahan data/foto, `notifyDataChanged()` menaikkan `dataVersion` dan memanggil `notifyListeners()`. Halaman lain yang memantau `dataVersion` di `didChangeDependencies()` otomatis memicu `_loadData()`.

4. **Bagaimana cara frontend menyimpan token login dan menangani token yang sudah kedaluwarsa?**
   > Token Sanctum disimpan di `SharedPreferences` (`tembakauid_token`). Interceptor `onRequest` di `ApiClient` otomatis memasang header `Authorization: Bearer <token>`. Jika server membalas `HTTP 401` (selain di endpoint `/auth/login`), interceptor `onError` memanggil callback `onUnauthorized` (`_handleUnauthorized`) untuk menghapus token dan mengembalikan `_RootGate` ke `LoginScreen`.

5. **Kenapa aturan potongan `-2 kg` per karung masih dihitung ulang di server padahal di Flutter sudah dihitung?**
   > Di Flutter (`AppConfig.potonganPerKarungKg`), perhitungan bersih dan subtotal hanya bersifat **pratinjau UI** agar petugas cepat melihat estimasi. Untuk mencegah manipulasi dari sisi client, perhitungan akhir (`berat_bersih_kg`, `subtotal`, dan validasi `berat_kotor_kg > 2`) tetap dikunci secara atomik di backend saat `POST /api/transaksi`.

6. **Bagaimana cara aplikasi Flutter menyesuaikan koneksi antara server lokal (laptop) dan server online (Railway)?**
   > Default URL sudah mengarah ke Railway (`AppConfig.railwayProductionBaseUrl`), namun pengguna tetap dapat mengetuk **Ubah** pada `LoginScreen` (`_ServerConfigDialog`) untuk mengganti alamat API secara dinamis (tersedia preset Cloud Railway, Wi-Fi LAN, Hotspot, USB/Localhost, dan Emulator). Perubahan disimpan ke `SharedPreferences`, dan `ApiClient._normalizeBaseUrl` otomatis merapikan trailing `/` serta menambahkan `/api` bila terlewat.

7. **Bagaimana cara kerja integrasi AI (Decision Tree & Fuzzy-AHP) di sisi frontend?**
   > Pada `SpkBaDialog` di Langkah 2 Pos Timbang, petugas mengisi 4 atribut mutu daun lalu menekan tombol evaluasi. Frontend memanggil dua endpoint sekaligus menggunakan `Future.wait` (`POST /api/ba/prediksi-mutu` dan `POST /api/spk/hitung-grade`), menampilkan skor Fuzzy-AHP beserta jalur keputusan Decision Tree, dan menerapkan rekomendasi grade serta harga ke baris karung yang dipilih.

8. **Bagaimana cara kerja fitur kamera scan barcode di Pos Timbang dan bagaimana jika dibuka di perangkat tanpa kamera/desktop?**
   > Di `PosTimbangPage`, kolom ketik `Barcode ID Mitra Bandol` tetap tersedia untuk input manual atau scanner USB, sementara di sisi kanan kolom (`suffixIcon`) ada ikon kamera yang membuka `BarcodeCameraScannerPage` berbasis `mobile_scanner`. Saat barcode/QR terbaca, halaman kamera otomatis tertutup, mengisi `_barcodeCtrl`, dan langsung mencari data mitra bandol ke API. Jika dibuka di desktop Windows/Linux non-web yang tidak didukung plugin kamera, fungsi `BarcodeCameraScannerPage.scan` menampilkan peringatan agar petugas memakai scanner USB atau ketik manual.

9. **Bagaimana frontend memastikan jam transaksi dan tampilan UI tetap responsif di berbagai ukuran layar?**
   > Jam WIB menggunakan `AuthProvider.syncServerTime()` yang menghitung offset terhadap `server_time` dari endpoint `/api/` dan diformat ke UTC+7 oleh `AppFormatters`. Untuk responsivitas, shell memakai `MediaQuery` (breakpoint `840px` untuk beralih antara `NavigationBar` dan `NavigationRail`), `LayoutBuilder`, `Wrap`, serta diuji pada ukuran ponsel sempit `360px` di `widget_test.dart` agar bebas overflow.

10. **Bagaimana cara menguji frontend (`flutter test`) tanpa bergantung pada server produksi yang hidup?**
    > Di `test/widget_test.dart`, pengujian memakai `SharedPreferences.setMockInitialValues({})`, menyuntikkan mock user via `auth.setTestUser(...)`, menyisipkan `InterceptorsWrapper` ke `auth.apiClient.dio` untuk mengembalikan respons JSON tiruan, dan memanfaatkan `cameraScannerOverride` pada `PosTimbangPage` untuk mensimulasikan hasil scan kamera tanpa perangkat keras kamera.

