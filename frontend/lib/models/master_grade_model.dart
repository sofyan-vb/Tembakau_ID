import '../core/utils/formatters.dart';

class MasterGrade {
  final int id;
  final String kodeTali;
  final String namaGrade;
  final int hargaPerKg;
  final String? keterangan;

  const MasterGrade({
    required this.id,
    required this.kodeTali,
    required this.namaGrade,
    required this.hargaPerKg,
    this.keterangan,
  });

  factory MasterGrade.fromJson(Map<String, dynamic> json) {
    return MasterGrade(
      id: AppFormatters.toInt(json['id']),
      kodeTali: (json['kode_tali'] ?? '').toString(),
      namaGrade: (json['nama_grade'] ?? '').toString(),
      hargaPerKg: AppFormatters.toInt(json['harga_per_kg']),
      keterangan: json['keterangan']?.toString(),
    );
  }
}
