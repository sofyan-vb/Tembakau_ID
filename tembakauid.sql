-- phpMyAdmin SQL Dump
-- version 5.2.0
-- https://www.phpmyadmin.net/
--
-- Host: localhost:3306
-- Generation Time: Dec 03, 2026 at 12:20 PM
-- Server version: 8.0.30
-- PHP Version: 8.2.30

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Database: `tembakauid`
--

-- --------------------------------------------------------

--
-- Table structure for table `cache`
--

CREATE TABLE `cache` (
  `key` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `value` mediumtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `expiration` int NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `cache_locks`
--

CREATE TABLE `cache_locks` (
  `key` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `owner` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `expiration` int NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `failed_jobs`
--

CREATE TABLE `failed_jobs` (
  `id` bigint UNSIGNED NOT NULL,
  `uuid` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `connection` text COLLATE utf8mb4_unicode_ci NOT NULL,
  `queue` text COLLATE utf8mb4_unicode_ci NOT NULL,
  `payload` longtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `exception` longtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `failed_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `jobs`
--

CREATE TABLE `jobs` (
  `id` bigint UNSIGNED NOT NULL,
  `queue` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `payload` longtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `attempts` tinyint UNSIGNED NOT NULL,
  `reserved_at` int UNSIGNED DEFAULT NULL,
  `available_at` int UNSIGNED NOT NULL,
  `created_at` int UNSIGNED NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `job_batches`
--

CREATE TABLE `job_batches` (
  `id` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `name` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `total_jobs` int NOT NULL,
  `pending_jobs` int NOT NULL,
  `failed_jobs` int NOT NULL,
  `failed_job_ids` longtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `options` mediumtext COLLATE utf8mb4_unicode_ci,
  `cancelled_at` int DEFAULT NULL,
  `created_at` int NOT NULL,
  `finished_at` int DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `langganan_saas`
--

CREATE TABLE `langganan_saas` (
  `id` bigint UNSIGNED NOT NULL,
  `nama_gudang` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `nama_paket` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'Premium Enterprise',
  `status_aktif` tinyint(1) NOT NULL DEFAULT '1',
  `kuota_baris_maks` int NOT NULL DEFAULT '10000',
  `berlaku_hingga` date NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `langganan_saas`
--

INSERT INTO `langganan_saas` (`id`, `nama_gudang`, `nama_paket`, `status_aktif`, `kuota_baris_maks`, `berlaku_hingga`) VALUES
(1, 'Gudang Tembakau Bapak Samsul', 'Premium Enterprise', 1, 10000, '2027-12-01');

-- --------------------------------------------------------

--
-- Table structure for table `master_grade`
--

CREATE TABLE `master_grade` (
  `id` bigint UNSIGNED NOT NULL,
  `kode_tali` varchar(30) COLLATE utf8mb4_unicode_ci NOT NULL,
  `nama_grade` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `harga_per_kg` int NOT NULL,
  `keterangan` varchar(150) COLLATE utf8mb4_unicode_ci DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `master_grade`
--

INSERT INTO `master_grade` (`id`, `kode_tali`, `nama_grade`, `harga_per_kg`, `keterangan`) VALUES
(1, 'TL-A01', 'Grade A', 70000, 'Daun kuning keemasan, kering merata, aroma khas kuat'),
(2, 'TL-B01', 'Grade B', 50000, 'Daun kuning kecoklatan, kekeringan baik, aroma cukup tajam'),
(3, 'TL-C01', 'Grade C', 40000, 'Daun campuran/bawah, kekeringan sedang, aroma standar');

-- --------------------------------------------------------

--
-- Table structure for table `migrations`
--

CREATE TABLE `migrations` (
  `id` int UNSIGNED NOT NULL,
  `migration` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `batch` int NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `migrations`
--

INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES
(1, '0001_01_01_000000_create_users_table', 1),
(2, '0001_01_01_000001_create_cache_table', 1),
(3, '0001_01_01_000002_create_jobs_table', 1),
(4, '2026_11_30_150748_create_personal_access_tokens_table', 1),
(5, '2026_11_30_151001_create_mitra_bandol_table', 1),
(6, '2026_11_30_151002_create_master_grade_table', 1),
(7, '2026_11_30_151003_create_transaksi_table', 1),
(8, '2026_11_30_151004_create_transaksi_detail_table', 1),
(9, '2026_11_30_151005_create_penilaian_mutu_spk_table', 1),
(10, '2026_11_30_151006_create_langganan_saas_table', 1);

-- --------------------------------------------------------

--
-- Table structure for table `mitra_bandol`
--

CREATE TABLE `mitra_bandol` (
  `id` bigint UNSIGNED NOT NULL,
  `barcode_id` varchar(30) COLLATE utf8mb4_unicode_ci NOT NULL,
  `nama_bandol` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `no_hp` varchar(25) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `asal_daerah` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `mitra_bandol`
--

INSERT INTO `mitra_bandol` (`id`, `barcode_id`, `nama_bandol`, `no_hp`, `asal_daerah`, `created_at`) VALUES
(1, 'BND-0824', 'Mas Beni', '081234567801', 'Pamekasan', '2026-11-30 17:00:55'),
(2, 'BND-0825', 'Pak Mat', '081234567802', 'Sumenep', '2026-11-30 17:00:55'),
(3, 'BND-0826', 'Haji Mansur', '081234567803', 'Sampang', '2026-11-30 17:00:55');

-- --------------------------------------------------------

--
-- Table structure for table `penilaian_mutu_spk`
--

CREATE TABLE `penilaian_mutu_spk` (
  `id` bigint UNSIGNED NOT NULL,
  `id_transaksi_detail` bigint UNSIGNED DEFAULT NULL,
  `c1_warna` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL,
  `c2_kekeringan` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL,
  `c3_aroma` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL,
  `c4_kerapian` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL,
  `hasil_ba_mutu` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `skor_fuzzy_ahp` decimal(6,4) DEFAULT NULL,
  `rekomendasi_grade` varchar(20) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `penilaian_mutu_spk`
--

INSERT INTO `penilaian_mutu_spk` (`id`, `id_transaksi_detail`, `c1_warna`, `c2_kekeringan`, `c3_aroma`, `c4_kerapian`, `hasil_ba_mutu`, `skor_fuzzy_ahp`, `rekomendasi_grade`, `created_at`) VALUES
(1, 1, '5', '4', '5', '4', 'Mutu Tinggi', '0.8740', 'Grade A', '2026-11-30 17:00:55'),
(2, 2, '4', '3', '4', '3', 'Mutu Sedang', '0.7200', 'Grade B', '2026-11-30 17:00:55'),
(3, 3, '4', '3', '4', '3', 'Mutu Sedang', '0.7200', 'Grade B', '2026-11-30 17:00:55'),
(4, 4, '2', '3', '2', '2', 'Mutu Standar', '0.4800', 'Grade C', '2026-11-30 17:00:55'),
(5, 5, '5', '4', '5', '4', 'Mutu Tinggi', '0.8740', 'Grade A', '2026-11-30 17:00:55'),
(6, 6, '5', '4', '5', '4', 'Mutu Tinggi', '0.8740', 'Grade A', '2026-11-30 17:00:55'),
(7, 7, '4', '3', '4', '3', 'Mutu Sedang', '0.7200', 'Grade B', '2026-11-30 17:00:55'),
(8, 8, '4', '3', '4', '3', 'Mutu Sedang', '0.7200', 'Grade B', '2026-11-30 17:00:55'),
(9, 9, '2', '3', '2', '2', 'Mutu Standar', '0.4800', 'Grade C', '2026-11-30 17:00:55'),
(10, 10, '5', '4', '5', '4', 'Mutu Tinggi', '0.8740', 'Grade A', '2026-11-30 17:00:55'),
(11, 11, '5', '4', '5', '4', 'Mutu Tinggi', '0.8740', 'Grade A', '2026-11-30 17:00:55'),
(12, 12, '4', '3', '4', '3', 'Mutu Sedang', '0.7200', 'Grade B', '2026-11-30 17:00:55'),
(13, 13, '2', '3', '2', '2', 'Mutu Standar', '0.4800', 'Grade C', '2026-11-30 17:00:55'),
(14, 14, '5', '4', '5', '4', 'Mutu Tinggi', '0.8740', 'Grade A', '2026-11-30 17:00:55'),
(15, 15, '4', '3', '4', '3', 'Mutu Sedang', '0.7200', 'Grade B', '2026-11-30 17:00:55'),
(16, 16, '4', '3', '4', '3', 'Mutu Sedang', '0.7200', 'Grade B', '2026-11-30 17:00:55'),
(17, 17, '4', '3', '4', '3', 'Mutu Sedang', '0.7200', 'Grade B', '2026-11-30 17:00:55'),
(18, 18, '4', '3', '4', '3', 'Mutu Sedang', '0.7200', 'Grade B', '2026-11-30 17:00:55'),
(19, 19, '5', '4', '5', '4', 'Mutu Tinggi', '0.8740', 'Grade A', '2026-11-30 17:00:55'),
(20, 20, '2', '3', '2', '2', 'Mutu Standar', '0.4800', 'Grade C', '2026-11-30 17:00:55');

-- --------------------------------------------------------

--
-- Table structure for table `personal_access_tokens`
--

CREATE TABLE `personal_access_tokens` (
  `id` bigint UNSIGNED NOT NULL,
  `tokenable_type` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `tokenable_id` bigint UNSIGNED NOT NULL,
  `name` text COLLATE utf8mb4_unicode_ci NOT NULL,
  `token` varchar(64) COLLATE utf8mb4_unicode_ci NOT NULL,
  `abilities` text COLLATE utf8mb4_unicode_ci,
  `last_used_at` timestamp NULL DEFAULT NULL,
  `expires_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `sessions`
--

CREATE TABLE `sessions` (
  `id` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `user_id` bigint UNSIGNED DEFAULT NULL,
  `ip_address` varchar(45) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `user_agent` text COLLATE utf8mb4_unicode_ci,
  `payload` longtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `last_activity` int NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `sessions`
--

INSERT INTO `sessions` (`id`, `user_id`, `ip_address`, `user_agent`, `payload`, `last_activity`) VALUES
('braETSxZgAJWXYYQOHUOfJFN0PIurX9qfE8ipgqY', NULL, '127.0.0.1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36 Edg/158.0.0.0', 'YTozOntzOjY6Il90b2tlbiI7czo0MDoiSjV0dks5WTZPNkpFRHNZNlZxY29RUzJtWnZJalVhOGFtUHVqQXpVMSI7czo5OiJfcHJldmlvdXMiO2E6Mjp7czozOiJ1cmwiO3M6MjE6Imh0dHA6Ly8xMjcuMC4wLjE6ODAwMCI7czo1OiJyb3V0ZSI7Tjt9czo2OiJfZmxhc2giO2E6Mjp7czozOiJvbGQiO2E6MDp7fXM6MzoibmV3IjthOjA6e319fQ==', 1796058133),
('RyxSbCA6Vg7HO4He0UODorP32NhMHhUUQZjLnYOx', NULL, '127.0.0.1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', 'YTozOntzOjY6Il90b2tlbiI7czo0MDoiOHo3VE94akh1WktQQlZzWEZtWHgyemNTU290NkZxdW9qdlB3Z1F6OCI7czo5OiJfcHJldmlvdXMiO2E6Mjp7czozOiJ1cmwiO3M6MjE6Imh0dHA6Ly8xMjcuMC4wLjE6ODAwMCI7czo1OiJyb3V0ZSI7Tjt9czo2OiJfZmxhc2giO2E6Mjp7czozOiJvbGQiO2E6MDp7fXM6MzoibmV3IjthOjA6e319fQ==', 1796058120);

-- --------------------------------------------------------

--
-- Table structure for table `transaksi`
--

CREATE TABLE `transaksi` (
  `id` bigint UNSIGNED NOT NULL,
  `no_nota` varchar(30) COLLATE utf8mb4_unicode_ci NOT NULL,
  `id_bandol` bigint UNSIGNED NOT NULL,
  `id_petugas` bigint UNSIGNED NOT NULL,
  `tanggal_waktu` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `total_kotor_kg` decimal(10,2) NOT NULL DEFAULT '0.00',
  `total_potongan_kg` decimal(10,2) NOT NULL DEFAULT '0.00',
  `total_bersih_kg` decimal(10,2) NOT NULL DEFAULT '0.00',
  `total_harga` bigint NOT NULL DEFAULT '0'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `transaksi`
--

INSERT INTO `transaksi` (`id`, `no_nota`, `id_bandol`, `id_petugas`, `tanggal_waktu`, `total_kotor_kg`, `total_potongan_kg`, `total_bersih_kg`, `total_harga`) VALUES
(1, 'TBK-20261125-001', 1, 2, '2026-11-25 09:15:00', '114.00', '4.00', '110.00', 6500000),
(2, 'TBK-20261125-002', 2, 2, '2026-11-25 13:15:00', '154.00', '4.00', '150.00', 6800000),
(3, 'TBK-20261127-001', 3, 2, '2026-11-27 10:15:00', '194.00', '4.00', '190.00', 13300000),
(4, 'TBK-20261127-002', 1, 2, '2026-11-27 14:15:00', '112.00', '2.00', '110.00', 5500000),
(5, 'TBK-20261128-001', 2, 2, '2026-11-28 08:15:00', '154.00', '4.00', '150.00', 6900000),
(6, 'TBK-20261128-002', 3, 2, '2026-11-28 11:15:00', '82.00', '2.00', '80.00', 5600000),
(7, 'TBK-20261129-001', 1, 2, '2026-11-29 09:15:00', '154.00', '4.00', '150.00', 8900000),
(8, 'TBK-20261129-002', 2, 2, '2026-11-29 15:15:00', '102.00', '2.00', '100.00', 4000000),
(9, 'TBK-20261130-001', 3, 2, '2026-11-30 09:15:00', '224.00', '4.00', '220.00', 13400000),
(10, 'TBK-20261130-002', 1, 2, '2026-11-30 14:15:00', '92.00', '2.00', '90.00', 4500000),
(11, 'TBK-20261201-001', 1, 2, '2026-12-01 08:15:00', '244.00', '4.00', '240.00', 12000000),
(12, 'TBK-20261201-002', 2, 2, '2026-12-01 10:15:00', '184.00', '4.00', '180.00', 9600000);

-- --------------------------------------------------------

--
-- Table structure for table `transaksi_detail`
--

CREATE TABLE `transaksi_detail` (
  `id` bigint UNSIGNED NOT NULL,
  `id_transaksi` bigint UNSIGNED NOT NULL,
  `id_grade` bigint UNSIGNED DEFAULT NULL,
  `kode_tali` varchar(30) COLLATE utf8mb4_unicode_ci NOT NULL,
  `harga_per_kg` int NOT NULL,
  `berat_kotor_kg` decimal(10,2) NOT NULL,
  `potongan_kg` decimal(5,2) NOT NULL DEFAULT '2.00',
  `berat_bersih_kg` decimal(10,2) NOT NULL,
  `subtotal` bigint NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `transaksi_detail`
--

INSERT INTO `transaksi_detail` (`id`, `id_transaksi`, `id_grade`, `kode_tali`, `harga_per_kg`, `berat_kotor_kg`, `potongan_kg`, `berat_bersih_kg`, `subtotal`) VALUES
(1, 1, 1, 'TL-A01', 70000, '52.00', '2.00', '50.00', 3500000),
(2, 1, 2, 'TL-B01', 50000, '62.00', '2.00', '60.00', 3000000),
(3, 2, 2, 'TL-B01', 50000, '82.00', '2.00', '80.00', 4000000),
(4, 2, 3, 'TL-C01', 40000, '72.00', '2.00', '70.00', 2800000),
(5, 3, 1, 'TL-A01', 70000, '102.00', '2.00', '100.00', 7000000),
(6, 3, 1, 'TL-A01', 70000, '92.00', '2.00', '90.00', 6300000),
(7, 4, 2, 'TL-B01', 50000, '112.00', '2.00', '110.00', 5500000),
(8, 5, 2, 'TL-B01', 50000, '92.00', '2.00', '90.00', 4500000),
(9, 5, 3, 'TL-C01', 40000, '62.00', '2.00', '60.00', 2400000),
(10, 6, 1, 'TL-A01', 70000, '82.00', '2.00', '80.00', 5600000),
(11, 7, 1, 'TL-A01', 70000, '72.00', '2.00', '70.00', 4900000),
(12, 7, 2, 'TL-B01', 50000, '82.00', '2.00', '80.00', 4000000),
(13, 8, 3, 'TL-C01', 40000, '102.00', '2.00', '100.00', 4000000),
(14, 9, 1, 'TL-A01', 70000, '122.00', '2.00', '120.00', 8400000),
(15, 9, 2, 'TL-B01', 50000, '102.00', '2.00', '100.00', 5000000),
(16, 10, 2, 'TL-B01', 50000, '92.00', '2.00', '90.00', 4500000),
(17, 11, 2, 'TL-B01', 50000, '122.00', '2.00', '120.00', 6000000),
(18, 11, 2, 'TL-B01', 50000, '122.00', '2.00', '120.00', 6000000),
(19, 12, 1, 'TL-A01', 70000, '82.00', '2.00', '80.00', 5600000),
(20, 12, 3, 'TL-C01', 40000, '102.00', '2.00', '100.00', 4000000);

-- --------------------------------------------------------

--
-- Table structure for table `users`
--

CREATE TABLE `users` (
  `id` bigint UNSIGNED NOT NULL,
  `nama` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `username` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL,
  `password_hash` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `role` enum('petugas','pemilik') COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'petugas',
  `shift` varchar(30) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'Shift Pagi',
  `remember_token` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `users`
--

INSERT INTO `users` (`id`, `nama`, `username`, `password_hash`, `role`, `shift`, `remember_token`, `created_at`) VALUES
(1, 'Bapak Samsul', 'samsul', '$2y$12$fhKcIOa2otvcJB.Ia7CrQe/sdAbwWQ5yoDK6VWvAiQgVuYKFqvWgO', 'pemilik', 'Shift Pagi', NULL, '2026-11-30 17:00:54'),
(2, 'Petugas Sortir', 'petugas', '$2y$12$fT/4qvS.2EtwrMKkSGLzSOq4mVuXJUjiBOlgbiSeD0UHDfXmI/VJa', 'petugas', 'Shift Pagi', NULL, '2026-11-30 17:00:55');

--
-- Indexes for dumped tables
--

--
-- Indexes for table `cache`
--
ALTER TABLE `cache`
  ADD PRIMARY KEY (`key`),
  ADD KEY `cache_expiration_index` (`expiration`);

--
-- Indexes for table `cache_locks`
--
ALTER TABLE `cache_locks`
  ADD PRIMARY KEY (`key`),
  ADD KEY `cache_locks_expiration_index` (`expiration`);

--
-- Indexes for table `failed_jobs`
--
ALTER TABLE `failed_jobs`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `failed_jobs_uuid_unique` (`uuid`);

--
-- Indexes for table `jobs`
--
ALTER TABLE `jobs`
  ADD PRIMARY KEY (`id`),
  ADD KEY `jobs_queue_index` (`queue`);

--
-- Indexes for table `job_batches`
--
ALTER TABLE `job_batches`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `langganan_saas`
--
ALTER TABLE `langganan_saas`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `master_grade`
--
ALTER TABLE `master_grade`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `master_grade_kode_tali_unique` (`kode_tali`);

--
-- Indexes for table `migrations`
--
ALTER TABLE `migrations`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `mitra_bandol`
--
ALTER TABLE `mitra_bandol`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `mitra_bandol_barcode_id_unique` (`barcode_id`);

--
-- Indexes for table `penilaian_mutu_spk`
--
ALTER TABLE `penilaian_mutu_spk`
  ADD PRIMARY KEY (`id`),
  ADD KEY `penilaian_mutu_spk_id_transaksi_detail_foreign` (`id_transaksi_detail`);

--
-- Indexes for table `personal_access_tokens`
--
ALTER TABLE `personal_access_tokens`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `personal_access_tokens_token_unique` (`token`),
  ADD KEY `personal_access_tokens_tokenable_type_tokenable_id_index` (`tokenable_type`,`tokenable_id`),
  ADD KEY `personal_access_tokens_expires_at_index` (`expires_at`);

--
-- Indexes for table `sessions`
--
ALTER TABLE `sessions`
  ADD PRIMARY KEY (`id`),
  ADD KEY `sessions_user_id_index` (`user_id`),
  ADD KEY `sessions_last_activity_index` (`last_activity`);

--
-- Indexes for table `transaksi`
--
ALTER TABLE `transaksi`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `transaksi_no_nota_unique` (`no_nota`),
  ADD KEY `transaksi_id_bandol_foreign` (`id_bandol`),
  ADD KEY `transaksi_id_petugas_foreign` (`id_petugas`),
  ADD KEY `transaksi_tanggal_waktu_index` (`tanggal_waktu`);

--
-- Indexes for table `transaksi_detail`
--
ALTER TABLE `transaksi_detail`
  ADD PRIMARY KEY (`id`),
  ADD KEY `transaksi_detail_id_transaksi_foreign` (`id_transaksi`),
  ADD KEY `transaksi_detail_id_grade_foreign` (`id_grade`);

--
-- Indexes for table `users`
--
ALTER TABLE `users`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `users_username_unique` (`username`);

--
-- AUTO_INCREMENT for dumped tables
--

--
-- AUTO_INCREMENT for table `failed_jobs`
--
ALTER TABLE `failed_jobs`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `jobs`
--
ALTER TABLE `jobs`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `langganan_saas`
--
ALTER TABLE `langganan_saas`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- AUTO_INCREMENT for table `master_grade`
--
ALTER TABLE `master_grade`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=4;

--
-- AUTO_INCREMENT for table `migrations`
--
ALTER TABLE `migrations`
  MODIFY `id` int UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=11;

--
-- AUTO_INCREMENT for table `mitra_bandol`
--
ALTER TABLE `mitra_bandol`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=4;

--
-- AUTO_INCREMENT for table `penilaian_mutu_spk`
--
ALTER TABLE `penilaian_mutu_spk`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=21;

--
-- AUTO_INCREMENT for table `personal_access_tokens`
--
ALTER TABLE `personal_access_tokens`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `transaksi`
--
ALTER TABLE `transaksi`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=13;

--
-- AUTO_INCREMENT for table `transaksi_detail`
--
ALTER TABLE `transaksi_detail`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=21;

--
-- AUTO_INCREMENT for table `users`
--
ALTER TABLE `users`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=3;

--
-- Constraints for dumped tables
--

--
-- Constraints for table `penilaian_mutu_spk`
--
ALTER TABLE `penilaian_mutu_spk`
  ADD CONSTRAINT `penilaian_mutu_spk_id_transaksi_detail_foreign` FOREIGN KEY (`id_transaksi_detail`) REFERENCES `transaksi_detail` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `transaksi`
--
ALTER TABLE `transaksi`
  ADD CONSTRAINT `transaksi_id_bandol_foreign` FOREIGN KEY (`id_bandol`) REFERENCES `mitra_bandol` (`id`),
  ADD CONSTRAINT `transaksi_id_petugas_foreign` FOREIGN KEY (`id_petugas`) REFERENCES `users` (`id`);

--
-- Constraints for table `transaksi_detail`
--
ALTER TABLE `transaksi_detail`
  ADD CONSTRAINT `transaksi_detail_id_grade_foreign` FOREIGN KEY (`id_grade`) REFERENCES `master_grade` (`id`),
  ADD CONSTRAINT `transaksi_detail_id_transaksi_foreign` FOREIGN KEY (`id_transaksi`) REFERENCES `transaksi` (`id`) ON DELETE CASCADE;
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
