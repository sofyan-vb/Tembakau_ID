import '../core/utils/formatters.dart';

class BaPrediksiResult {
  final String kelasMutu;
  final String rekomendasiGrade;
  final double confidence;
  final Map<String, String> atributTernormalisasi;
  final List<String> jalurKeputusan;

  const BaPrediksiResult({
    required this.kelasMutu,
    required this.rekomendasiGrade,
    required this.confidence,
    required this.atributTernormalisasi,
    required this.jalurKeputusan,
  });

  factory BaPrediksiResult.fromJson(Map<String, dynamic> json) {
    final normRaw =
        json['atribut_ternormalisasi'] as Map<String, dynamic>? ?? const {};
    final jalurRaw = json['jalur_keputusan'] as List<dynamic>? ?? const [];
    return BaPrediksiResult(
      kelasMutu: (json['kelas_mutu'] ?? '').toString(),
      rekomendasiGrade: (json['rekomendasi_grade'] ?? '').toString(),
      confidence: AppFormatters.toDouble(json['confidence']),
      atributTernormalisasi: normRaw.map(
        (key, value) => MapEntry(key, value.toString()),
      ),
      jalurKeputusan: jalurRaw.map((e) => e.toString()).toList(),
    );
  }
}

class RentangHarga {
  final int min;
  final int max;
  final int acuan;

  const RentangHarga({
    required this.min,
    required this.max,
    required this.acuan,
  });

  factory RentangHarga.fromJson(Map<String, dynamic> json) {
    return RentangHarga(
      min: AppFormatters.toInt(json['min']),
      max: AppFormatters.toInt(json['max']),
      acuan: AppFormatters.toInt(json['acuan']),
    );
  }
}

class FuzzyAhpResult {
  final double skorFuzzyAhp;
  final String rekomendasiGrade;
  final RentangHarga rentangHargaPerKg;
  final Map<String, double> bobotKriteria;

  const FuzzyAhpResult({
    required this.skorFuzzyAhp,
    required this.rekomendasiGrade,
    required this.rentangHargaPerKg,
    required this.bobotKriteria,
  });

  factory FuzzyAhpResult.fromJson(Map<String, dynamic> json) {
    final bobotRaw =
        json['bobot_kriteria'] as Map<String, dynamic>? ?? const {};
    return FuzzyAhpResult(
      skorFuzzyAhp: AppFormatters.toDouble(json['skor_fuzzy_ahp']),
      rekomendasiGrade: (json['rekomendasi_grade'] ?? '').toString(),
      rentangHargaPerKg: RentangHarga.fromJson(
        Map<String, dynamic>.from(
          json['rentang_harga_per_kg'] as Map? ?? const {},
        ),
      ),
      bobotKriteria: bobotRaw.map(
        (key, value) => MapEntry(key, AppFormatters.toDouble(value)),
      ),
    );
  }
}
