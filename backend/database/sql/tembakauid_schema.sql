-- Skema Basis Data TembakauID (MySQL / MariaDB)
-- Sesuai Dokumen Teknis Pengembangan MVP Kelompok 5 (UIM)

CREATE DATABASE IF NOT EXISTS tembakauid CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE tembakauid;

CREATE TABLE IF NOT EXISTS users (
  id INT AUTO_INCREMENT PRIMARY KEY,
  nama VARCHAR(100) NOT NULL,
  username VARCHAR(50) NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL,
  role ENUM('petugas', 'pemilik') NOT NULL DEFAULT 'petugas',
  shift VARCHAR(30) DEFAULT 'Shift Pagi',
  remember_token VARCHAR(100) NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS mitra_bandol (
  id INT AUTO_INCREMENT PRIMARY KEY,
  barcode_id VARCHAR(30) NOT NULL UNIQUE,
  nama_bandol VARCHAR(100) NOT NULL,
  no_hp VARCHAR(25) NULL,
  asal_daerah VARCHAR(100) NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS master_grade (
  id INT AUTO_INCREMENT PRIMARY KEY,
  kode_tali VARCHAR(30) NOT NULL UNIQUE,
  nama_grade VARCHAR(20) NOT NULL,
  harga_per_kg INT NOT NULL,
  keterangan VARCHAR(150) NULL
);

CREATE TABLE IF NOT EXISTS transaksi (
  id INT AUTO_INCREMENT PRIMARY KEY,
  no_nota VARCHAR(30) NOT NULL UNIQUE,
  id_bandol INT NOT NULL,
  id_petugas INT NOT NULL,
  tanggal_waktu DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  total_kotor_kg DECIMAL(10,2) NOT NULL DEFAULT 0,
  total_potongan_kg DECIMAL(10,2) NOT NULL DEFAULT 0,
  total_bersih_kg DECIMAL(10,2) NOT NULL DEFAULT 0,
  total_harga BIGINT NOT NULL DEFAULT 0,
  INDEX idx_transaksi_tanggal_waktu (tanggal_waktu),
  FOREIGN KEY (id_bandol) REFERENCES mitra_bandol(id),
  FOREIGN KEY (id_petugas) REFERENCES users(id)
);

CREATE TABLE IF NOT EXISTS transaksi_detail (
  id INT AUTO_INCREMENT PRIMARY KEY,
  id_transaksi INT NOT NULL,
  id_grade INT NULL,
  kode_tali VARCHAR(30) NOT NULL,
  harga_per_kg INT NOT NULL,
  berat_kotor_kg DECIMAL(10,2) NOT NULL,
  potongan_kg DECIMAL(5,2) NOT NULL DEFAULT 2.00,
  berat_bersih_kg DECIMAL(10,2) NOT NULL,
  subtotal BIGINT NOT NULL,
  FOREIGN KEY (id_transaksi) REFERENCES transaksi(id) ON DELETE CASCADE,
  FOREIGN KEY (id_grade) REFERENCES master_grade(id)
);

CREATE TABLE IF NOT EXISTS penilaian_mutu_spk (
  id INT AUTO_INCREMENT PRIMARY KEY,
  id_transaksi_detail INT NULL,
  c1_warna VARCHAR(50) NOT NULL,
  c2_kekeringan VARCHAR(50) NOT NULL,
  c3_aroma VARCHAR(50) NOT NULL,
  c4_kerapian VARCHAR(50) NOT NULL,
  hasil_ba_mutu VARCHAR(50) NULL,
  skor_fuzzy_ahp DECIMAL(6,4) NULL,
  rekomendasi_grade VARCHAR(20) NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (id_transaksi_detail) REFERENCES transaksi_detail(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS langganan_saas (
  id INT AUTO_INCREMENT PRIMARY KEY,
  nama_gudang VARCHAR(100) NOT NULL,
  nama_paket VARCHAR(100) NOT NULL DEFAULT 'Premium Enterprise',
  status_aktif TINYINT(1) NOT NULL DEFAULT 1,
  kuota_baris_maks INT NOT NULL DEFAULT 10000,
  berlaku_hingga DATE NOT NULL
);
