import '../core/utils/formatters.dart';

class BerandaUserInfo {
  final String nama;
  final String role;
  final String? shift;
  final String? fotoProfil;

  const BerandaUserInfo({
    required this.nama,
    required this.role,
    this.shift,
    this.fotoProfil,
  });

  factory BerandaUserInfo.fromJson(Map<String, dynamic> json) {
    return BerandaUserInfo(
      nama: (json['nama'] ?? '').toString(),
      role: (json['role'] ?? '').toString(),
      shift: json['shift']?.toString(),
      fotoProfil: json['foto_profil']?.toString(),
    );
  }
}

class RingkasanHariIni {
  final double totalTonaseKg;
  final int jumlahBandol;
  final int totalNilaiPembelian;
  final int estimasiHppPerKg;

  const RingkasanHariIni({
    required this.totalTonaseKg,
    required this.jumlahBandol,
    required this.totalNilaiPembelian,
    required this.estimasiHppPerKg,
  });

  factory RingkasanHariIni.fromJson(Map<String, dynamic> json) {
    return RingkasanHariIni(
      totalTonaseKg: AppFormatters.toDouble(json['total_tonase_kg']),
      jumlahBandol: AppFormatters.toInt(json['jumlah_bandol']),
      totalNilaiPembelian: AppFormatters.toInt(json['total_nilai_pembelian']),
      estimasiHppPerKg: AppFormatters.toInt(json['estimasi_hpp_per_kg']),
    );
  }
}

class GrafikHariItem {
  final String tanggal;
  final String label;
  final double totalKg;

  const GrafikHariItem({
    required this.tanggal,
    required this.label,
    required this.totalKg,
  });

  factory GrafikHariItem.fromJson(Map<String, dynamic> json) {
    return GrafikHariItem(
      tanggal: (json['tanggal'] ?? '').toString(),
      label: (json['label'] ?? '').toString(),
      totalKg: AppFormatters.toDouble(json['total_kg']),
    );
  }
}

class BerandaData {
  final BerandaUserInfo user;
  final String tanggalServer;
  final RingkasanHariIni ringkasanHariIni;
  final List<GrafikHariItem> grafik7Hari;

  const BerandaData({
    required this.user,
    required this.tanggalServer,
    required this.ringkasanHariIni,
    required this.grafik7Hari,
  });

  factory BerandaData.fromJson(Map<String, dynamic> json) {
    final grafikRaw = json['grafik_7_hari'] as List<dynamic>? ?? const [];
    return BerandaData(
      user: BerandaUserInfo.fromJson(
        Map<String, dynamic>.from(json['user'] as Map? ?? const {}),
      ),
      tanggalServer: (json['tanggal_server'] ?? '').toString(),
      ringkasanHariIni: RingkasanHariIni.fromJson(
        Map<String, dynamic>.from(
          json['ringkasan_hari_ini'] as Map? ?? const {},
        ),
      ),
      grafik7Hari: grafikRaw
          .map(
            (e) => GrafikHariItem.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList(),
    );
  }
}
