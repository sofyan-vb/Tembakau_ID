import '../core/utils/formatters.dart';

class DatasetExportRecord {
  final String noNota;
  final String tanggalWaktu;
  final String barcodeBandol;
  final String namaBandol;
  final String? asalDaerah;
  final String kodeTali;
  final String namaGrade;
  final int hargaPerKg;
  final double beratKotorKg;
  final double potonganKg;
  final double beratBersihKg;
  final int subtotal;
  final String? c1Warna;
  final String? c2Kekeringan;
  final String? c3Aroma;
  final String? c4Kerapian;
  final String? hasilBaMutu;
  final double? skorFuzzyAhp;
  final String? rekomendasiGrade;

  const DatasetExportRecord({
    required this.noNota,
    required this.tanggalWaktu,
    required this.barcodeBandol,
    required this.namaBandol,
    this.asalDaerah,
    required this.kodeTali,
    required this.namaGrade,
    required this.hargaPerKg,
    required this.beratKotorKg,
    required this.potonganKg,
    required this.beratBersihKg,
    required this.subtotal,
    this.c1Warna,
    this.c2Kekeringan,
    this.c3Aroma,
    this.c4Kerapian,
    this.hasilBaMutu,
    this.skorFuzzyAhp,
    this.rekomendasiGrade,
  });

  factory DatasetExportRecord.fromJson(Map<String, dynamic> json) {
    return DatasetExportRecord(
      noNota: (json['no_nota'] ?? '').toString(),
      tanggalWaktu: (json['tanggal_waktu'] ?? '').toString(),
      barcodeBandol: (json['barcode_bandol'] ?? '').toString(),
      namaBandol: (json['nama_bandol'] ?? '').toString(),
      asalDaerah: json['asal_daerah']?.toString(),
      kodeTali: (json['kode_tali'] ?? '').toString(),
      namaGrade: (json['nama_grade'] ?? '').toString(),
      hargaPerKg: AppFormatters.toInt(json['harga_per_kg']),
      beratKotorKg: AppFormatters.toDouble(json['berat_kotor_kg']),
      potonganKg: AppFormatters.toDouble(json['potongan_kg']),
      beratBersihKg: AppFormatters.toDouble(json['berat_bersih_kg']),
      subtotal: AppFormatters.toInt(json['subtotal']),
      c1Warna: json['c1_warna']?.toString(),
      c2Kekeringan: json['c2_kekeringan']?.toString(),
      c3Aroma: json['c3_aroma']?.toString(),
      c4Kerapian: json['c4_kerapian']?.toString(),
      hasilBaMutu: json['hasil_ba_mutu']?.toString(),
      skorFuzzyAhp: json['skor_fuzzy_ahp'] == null
          ? null
          : AppFormatters.toDouble(json['skor_fuzzy_ahp']),
      rekomendasiGrade: json['rekomendasi_grade']?.toString(),
    );
  }
}

class DatasetExportResponse {
  final int totalRecords;
  final List<DatasetExportRecord> data;

  const DatasetExportResponse({required this.totalRecords, required this.data});

  factory DatasetExportResponse.fromJson(Map<String, dynamic> json) {
    final rows = json['data'] as List<dynamic>? ?? const [];
    return DatasetExportResponse(
      totalRecords: AppFormatters.toInt(json['total_records']),
      data: rows
          .map(
            (e) =>
                DatasetExportRecord.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList(),
    );
  }
}
