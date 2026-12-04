import '../core/utils/formatters.dart';
import 'user_model.dart';

class LayananSaas {
  final String namaGudang;
  final String namaPaket;
  final bool statusAktif;
  final String labelStatus;
  final String? berlakuHingga;
  final int totalBarisTersimpan;
  final int kuotaBarisMaks;
  final double persentaseKuota;

  const LayananSaas({
    required this.namaGudang,
    required this.namaPaket,
    required this.statusAktif,
    required this.labelStatus,
    this.berlakuHingga,
    required this.totalBarisTersimpan,
    required this.kuotaBarisMaks,
    required this.persentaseKuota,
  });

  factory LayananSaas.fromJson(Map<String, dynamic> json) {
    return LayananSaas(
      namaGudang: (json['nama_gudang'] ?? '').toString(),
      namaPaket: (json['nama_paket'] ?? '').toString(),
      statusAktif: json['status_aktif'] == true,
      labelStatus: (json['label_status'] ?? '').toString(),
      berlakuHingga: json['berlaku_hingga']?.toString(),
      totalBarisTersimpan: AppFormatters.toInt(json['total_baris_tersimpan']),
      kuotaBarisMaks: AppFormatters.toInt(json['kuota_baris_maks']),
      persentaseKuota: AppFormatters.toDouble(json['persentase_kuota']),
    );
  }
}

class ProfilSaasData {
  final UserModel pemilik;
  final UserModel penggunaAktif;
  final LayananSaas layananSaas;

  const ProfilSaasData({
    required this.pemilik,
    required this.penggunaAktif,
    required this.layananSaas,
  });

  factory ProfilSaasData.fromJson(Map<String, dynamic> json) {
    return ProfilSaasData(
      pemilik: UserModel.fromJson(
        Map<String, dynamic>.from(json['pemilik'] as Map? ?? const {}),
      ),
      penggunaAktif: UserModel.fromJson(
        Map<String, dynamic>.from(json['pengguna_aktif'] as Map? ?? const {}),
      ),
      layananSaas: LayananSaas.fromJson(
        Map<String, dynamic>.from(json['layanan_saas'] as Map? ?? const {}),
      ),
    );
  }
}
