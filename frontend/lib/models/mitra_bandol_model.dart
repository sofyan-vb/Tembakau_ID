import '../core/utils/formatters.dart';

class MitraBandol {
  final int id;
  final String barcodeId;
  final String namaBandol;
  final String? noHp;
  final String? asalDaerah;
  final String label;

  const MitraBandol({
    required this.id,
    required this.barcodeId,
    required this.namaBandol,
    this.noHp,
    this.asalDaerah,
    required this.label,
  });

  factory MitraBandol.fromJson(Map<String, dynamic> json) {
    final nama = (json['nama_bandol'] ?? '').toString();
    final barcode = (json['barcode_id'] ?? '').toString();
    return MitraBandol(
      id: AppFormatters.toInt(json['id']),
      barcodeId: barcode,
      namaBandol: nama,
      noHp: json['no_hp']?.toString(),
      asalDaerah: json['asal_daerah']?.toString(),
      label: (json['label'] ?? '$nama ($barcode)').toString(),
    );
  }
}
