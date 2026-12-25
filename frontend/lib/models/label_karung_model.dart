import '../core/utils/formatters.dart';
import 'mitra_bandol_model.dart';
import 'transaksi_model.dart';

class LabelKarungItem {
  final int id;
  final String kodeLabel;
  final String namaGudang;
  final int idBandol;
  final int? idGrade;
  final String kodeTali;
  final String namaGrade;
  final int hargaPerKg;
  final double? beratKotorKg;
  final double potonganKg;
  final double? beratBersihKg;
  final int? subtotal;
  final PenilaianMutuInput? penilaianMutu;
  final String? catatan;
  final String status;
  final int? idTransaksi;
  final String? noNota;
  final String? scannedAt;
  final String? createdAt;
  final String? createdBy;
  final MitraBandol bandol;

  const LabelKarungItem({
    required this.id,
    required this.kodeLabel,
    required this.namaGudang,
    required this.idBandol,
    this.idGrade,
    required this.kodeTali,
    required this.namaGrade,
    required this.hargaPerKg,
    this.beratKotorKg,
    required this.potonganKg,
    this.beratBersihKg,
    this.subtotal,
    this.penilaianMutu,
    this.catatan,
    required this.status,
    this.idTransaksi,
    this.noNota,
    this.scannedAt,
    this.createdAt,
    this.createdBy,
    required this.bandol,
  });

  bool get isTersedia => status.toUpperCase() == 'TERSEDIA';
  bool get isTerpakai => status.toUpperCase() == 'TERPAKAI';
  bool get hasBerat => beratKotorKg != null && beratKotorKg! > 0;

  factory LabelKarungItem.fromJson(Map<String, dynamic> json) {
    final mutuRaw = json['penilaian_mutu'];
    PenilaianMutuInput? parsedMutu;
    if (mutuRaw is Map) {
      final m = Map<String, dynamic>.from(mutuRaw);
      final c1 = AppFormatters.toInt(m['c1_warna']);
      final c2 = AppFormatters.toInt(m['c2_kekeringan']);
      final c3 = AppFormatters.toInt(m['c3_aroma']);
      final c4 = AppFormatters.toInt(m['c4_kerapian']);
      if (c1 >= 1 && c2 >= 1 && c3 >= 1 && c4 >= 1) {
        parsedMutu = PenilaianMutuInput(
          c1Warna: c1,
          c2Kekeringan: c2,
          c3Aroma: c3,
          c4Kerapian: c4,
          ringkasanHasil: 'Dari Label ${json['kode_label'] ?? ''}',
        );
      }
    }

    final bandolMap = Map<String, dynamic>.from(
      json['bandol'] as Map? ?? const {},
    );

    return LabelKarungItem(
      id: AppFormatters.toInt(json['id']),
      kodeLabel: (json['kode_label'] ?? '').toString(),
      namaGudang: (json['nama_gudang'] ?? 'Gudang TembakauID').toString(),
      idBandol: AppFormatters.toInt(json['id_bandol']),
      idGrade: json['id_grade'] == null ? null : AppFormatters.toInt(json['id_grade']),
      kodeTali: (json['kode_tali'] ?? '').toString(),
      namaGrade: (json['nama_grade'] ?? 'Custom').toString(),
      hargaPerKg: AppFormatters.toInt(json['harga_per_kg']),
      beratKotorKg: json['berat_kotor_kg'] == null
          ? null
          : AppFormatters.toDouble(json['berat_kotor_kg']),
      potonganKg: AppFormatters.toDouble(json['potongan_kg'], 2.0),
      beratBersihKg: json['berat_bersih_kg'] == null
          ? null
          : AppFormatters.toDouble(json['berat_bersih_kg']),
      subtotal: json['subtotal'] == null
          ? null
          : AppFormatters.toInt(json['subtotal']),
      penilaianMutu: parsedMutu,
      catatan: json['catatan']?.toString(),
      status: (json['status'] ?? 'TERSEDIA').toString(),
      idTransaksi: json['id_transaksi'] == null
          ? null
          : AppFormatters.toInt(json['id_transaksi']),
      noNota: json['no_nota']?.toString(),
      scannedAt: json['scanned_at']?.toString(),
      createdAt: json['created_at']?.toString(),
      createdBy: json['created_by']?.toString(),
      bandol: MitraBandol.fromJson(bandolMap),
    );
  }
}
