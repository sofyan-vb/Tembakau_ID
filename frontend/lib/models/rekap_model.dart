import '../core/utils/formatters.dart';

class RekapBandolItem {
  final int idBandol;
  final String barcodeId;
  final String namaBandol;
  final int jumlahTransaksi;
  final double totalBersihKg;
  final int totalHarga;

  const RekapBandolItem({
    required this.idBandol,
    required this.barcodeId,
    required this.namaBandol,
    required this.jumlahTransaksi,
    required this.totalBersihKg,
    required this.totalHarga,
  });

  factory RekapBandolItem.fromJson(Map<String, dynamic> json) {
    return RekapBandolItem(
      idBandol: AppFormatters.toInt(json['id_bandol']),
      barcodeId: (json['barcode_id'] ?? '').toString(),
      namaBandol: (json['nama_bandol'] ?? '').toString(),
      jumlahTransaksi: AppFormatters.toInt(json['jumlah_transaksi']),
      totalBersihKg: AppFormatters.toDouble(json['total_bersih_kg']),
      totalHarga: AppFormatters.toInt(json['total_harga']),
    );
  }
}

class RekapTransaksiItem {
  final int idTransaksi;
  final String noNota;
  final int idBandol;
  final String barcodeId;
  final String namaBandol;
  final String waktu;
  final double totalBersihKg;
  final int totalHarga;

  const RekapTransaksiItem({
    required this.idTransaksi,
    required this.noNota,
    required this.idBandol,
    required this.barcodeId,
    required this.namaBandol,
    required this.waktu,
    required this.totalBersihKg,
    required this.totalHarga,
  });

  factory RekapTransaksiItem.fromJson(Map<String, dynamic> json) {
    return RekapTransaksiItem(
      idTransaksi: AppFormatters.toInt(json['id_transaksi']),
      noNota: (json['no_nota'] ?? '').toString(),
      idBandol: AppFormatters.toInt(json['id_bandol']),
      barcodeId: (json['barcode_id'] ?? '').toString(),
      namaBandol: (json['nama_bandol'] ?? '').toString(),
      waktu: (json['waktu'] ?? '').toString(),
      totalBersihKg: AppFormatters.toDouble(json['total_bersih_kg']),
      totalHarga: AppFormatters.toInt(json['total_harga']),
    );
  }
}

class RekapHarianResponse {
  final String tanggal;
  final List<RekapBandolItem> data;
  final List<RekapTransaksiItem> daftarTransaksi;

  const RekapHarianResponse({
    required this.tanggal,
    required this.data,
    this.daftarTransaksi = const [],
  });

  int get totalTransaksi =>
      data.fold(0, (sum, item) => sum + item.jumlahTransaksi);

  double get totalBersihKg =>
      data.fold(0.0, (sum, item) => sum + item.totalBersihKg);

  int get totalHarga => data.fold(0, (sum, item) => sum + item.totalHarga);

  factory RekapHarianResponse.fromJson(Map<String, dynamic> json) {
    final rows = json['data'] as List<dynamic>? ?? const [];
    final txRows = json['daftar_transaksi'] as List<dynamic>? ?? const [];
    return RekapHarianResponse(
      tanggal: (json['tanggal'] ?? '').toString(),
      data: rows
          .map(
            (e) => RekapBandolItem.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList(),
      daftarTransaksi: txRows
          .map(
            (e) => RekapTransaksiItem.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList(),
    );
  }
}

class HppPeriode {
  final String tanggalMulai;
  final String tanggalSelesai;

  const HppPeriode({
    required this.tanggalMulai,
    required this.tanggalSelesai,
  });

  factory HppPeriode.fromJson(Map<String, dynamic> json) {
    return HppPeriode(
      tanggalMulai: (json['tanggal_mulai'] ?? '').toString(),
      tanggalSelesai: (json['tanggal_selesai'] ?? '').toString(),
    );
  }
}

class HppRingkasan {
  final int totalTransaksi;
  final double totalBersihKg;
  final int totalNilaiPembelian;
  final int rataRataHppPerKg;

  const HppRingkasan({
    required this.totalTransaksi,
    required this.totalBersihKg,
    required this.totalNilaiPembelian,
    required this.rataRataHppPerKg,
  });

  factory HppRingkasan.fromJson(Map<String, dynamic> json) {
    return HppRingkasan(
      totalTransaksi: AppFormatters.toInt(json['total_transaksi']),
      totalBersihKg: AppFormatters.toDouble(json['total_bersih_kg']),
      totalNilaiPembelian: AppFormatters.toInt(json['total_nilai_pembelian']),
      rataRataHppPerKg: AppFormatters.toInt(json['rata_rata_hpp_per_kg']),
    );
  }
}

class DistribusiGradeItem {
  final String namaGrade;
  final double totalKg;
  final double persentase;
  final int totalNilai;
  final int jumlahKarung;

  const DistribusiGradeItem({
    required this.namaGrade,
    required this.totalKg,
    required this.persentase,
    required this.totalNilai,
    required this.jumlahKarung,
  });

  factory DistribusiGradeItem.fromJson(Map<String, dynamic> json) {
    return DistribusiGradeItem(
      namaGrade: (json['nama_grade'] ?? '').toString(),
      totalKg: AppFormatters.toDouble(json['total_kg']),
      persentase: AppFormatters.toDouble(json['persentase']),
      totalNilai: AppFormatters.toInt(json['total_nilai']),
      jumlahKarung: AppFormatters.toInt(json['jumlah_karung']),
    );
  }
}

class TrenHarianItem {
  final String tanggal;
  final double totalKg;
  final int totalHarga;
  final int hppPerKg;

  const TrenHarianItem({
    required this.tanggal,
    required this.totalKg,
    required this.totalHarga,
    required this.hppPerKg,
  });

  factory TrenHarianItem.fromJson(Map<String, dynamic> json) {
    return TrenHarianItem(
      tanggal: (json['tanggal'] ?? '').toString(),
      totalKg: AppFormatters.toDouble(json['total_kg']),
      totalHarga: AppFormatters.toInt(json['total_harga']),
      hppPerKg: AppFormatters.toInt(json['hpp_per_kg']),
    );
  }
}

class HppTrenData {
  final HppPeriode periode;
  final HppRingkasan ringkasan;
  final List<DistribusiGradeItem> distribusiGrade;
  final List<TrenHarianItem> trenHarian;

  const HppTrenData({
    required this.periode,
    required this.ringkasan,
    required this.distribusiGrade,
    required this.trenHarian,
  });

  factory HppTrenData.fromJson(Map<String, dynamic> json) {
    final grades = json['distribusi_grade'] as List<dynamic>? ?? const [];
    final tren = json['tren_harian'] as List<dynamic>? ?? const [];
    return HppTrenData(
      periode: HppPeriode.fromJson(
        Map<String, dynamic>.from(json['periode'] as Map? ?? const {}),
      ),
      ringkasan: HppRingkasan.fromJson(
        Map<String, dynamic>.from(json['ringkasan'] as Map? ?? const {}),
      ),
      distribusiGrade: grades
          .map(
            (e) =>
                DistribusiGradeItem.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList(),
      trenHarian: tren
          .map(
            (e) => TrenHarianItem.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList(),
    );
  }
}
