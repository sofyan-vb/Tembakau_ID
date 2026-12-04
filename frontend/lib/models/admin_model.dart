import '../core/utils/formatters.dart';

class AdminUserItem {
  final int id;
  final String nama;
  final String username;
  final String role;
  final String shift;
  final bool isActive;
  final String? fotoProfil;
  final int transaksiCount;

  const AdminUserItem({
    required this.id,
    required this.nama,
    required this.username,
    required this.role,
    required this.shift,
    required this.isActive,
    this.fotoProfil,
    required this.transaksiCount,
  });

  factory AdminUserItem.fromJson(Map<String, dynamic> json) {
    return AdminUserItem(
      id: AppFormatters.toInt(json['id']),
      nama: (json['nama'] ?? '').toString(),
      username: (json['username'] ?? '').toString(),
      role: (json['role'] ?? 'petugas').toString(),
      shift: (json['shift'] ?? 'Shift Pagi').toString(),
      isActive: json['is_active'] != false,
      fotoProfil: json['foto_profil']?.toString(),
      transaksiCount: AppFormatters.toInt(json['transaksi_count']),
    );
  }
}

class AdminSystemSummary {
  final int totalPengguna;
  final int penggunaAktif;
  final int jumlahAdmin;
  final int jumlahPemilik;
  final int jumlahPetugas;
  final int totalTransaksi;
  final int totalBandol;

  const AdminSystemSummary({
    required this.totalPengguna,
    required this.penggunaAktif,
    required this.jumlahAdmin,
    required this.jumlahPemilik,
    required this.jumlahPetugas,
    required this.totalTransaksi,
    required this.totalBandol,
  });

  factory AdminSystemSummary.fromJson(Map<String, dynamic> json) {
    return AdminSystemSummary(
      totalPengguna: AppFormatters.toInt(json['total_pengguna']),
      penggunaAktif: AppFormatters.toInt(json['pengguna_aktif']),
      jumlahAdmin: AppFormatters.toInt(json['jumlah_admin']),
      jumlahPemilik: AppFormatters.toInt(json['jumlah_pemilik']),
      jumlahPetugas: AppFormatters.toInt(json['jumlah_petugas']),
      totalTransaksi: AppFormatters.toInt(json['total_transaksi']),
      totalBandol: AppFormatters.toInt(json['total_bandol']),
    );
  }
}

class AdminSaasConfig {
  final int? id;
  final String namaGudang;
  final String namaPaket;
  final bool statusAktif;
  final String? berlakuHingga;
  final int totalBarisTersimpan;
  final int kuotaBarisMaks;
  final double persentaseKuota;

  const AdminSaasConfig({
    this.id,
    required this.namaGudang,
    required this.namaPaket,
    required this.statusAktif,
    this.berlakuHingga,
    required this.totalBarisTersimpan,
    required this.kuotaBarisMaks,
    required this.persentaseKuota,
  });

  factory AdminSaasConfig.fromJson(Map<String, dynamic> json) {
    return AdminSaasConfig(
      id: json['id'] == null ? null : AppFormatters.toInt(json['id']),
      namaGudang: (json['nama_gudang'] ?? 'Gudang TembakauID').toString(),
      namaPaket: (json['nama_paket'] ?? 'Premium Enterprise').toString(),
      statusAktif: json['status_aktif'] == true,
      berlakuHingga: json['berlaku_hingga']?.toString(),
      totalBarisTersimpan: AppFormatters.toInt(json['total_baris_tersimpan']),
      kuotaBarisMaks: AppFormatters.toInt(json['kuota_baris_maks'], 10000),
      persentaseKuota: AppFormatters.toDouble(json['persentase_kuota']),
    );
  }
}

class AdminOverviewData {
  final AdminSystemSummary ringkasanSistem;
  final AdminSaasConfig layananSaas;

  const AdminOverviewData({
    required this.ringkasanSistem,
    required this.layananSaas,
  });

  factory AdminOverviewData.fromJson(Map<String, dynamic> json) {
    return AdminOverviewData(
      ringkasanSistem: AdminSystemSummary.fromJson(
        Map<String, dynamic>.from(
          json['ringkasan_sistem'] as Map? ?? const {},
        ),
      ),
      layananSaas: AdminSaasConfig.fromJson(
        Map<String, dynamic>.from(
          json['layanan_saas'] as Map? ?? const {},
        ),
      ),
    );
  }
}
