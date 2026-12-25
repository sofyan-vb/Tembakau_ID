import '../core/config/app_config.dart';
import '../core/utils/formatters.dart';

class PenilaianMutuInput {
  final int c1Warna;
  final int c2Kekeringan;
  final int c3Aroma;
  final int c4Kerapian;
  final String? ringkasanHasil;

  const PenilaianMutuInput({
    required this.c1Warna,
    required this.c2Kekeringan,
    required this.c3Aroma,
    required this.c4Kerapian,
    this.ringkasanHasil,
  });

  Map<String, dynamic> toJson() => {
    'c1_warna': c1Warna,
    'c2_kekeringan': c2Kekeringan,
    'c3_aroma': c3Aroma,
    'c4_kerapian': c4Kerapian,
  };
}

class KarungDraftItem {
  int? idLabelKarung;
  String? kodeLabel;
  String kodeTali;
  int hargaPerKg;
  double beratKotorKg;
  PenilaianMutuInput? penilaianMutu;

  KarungDraftItem({
    this.idLabelKarung,
    this.kodeLabel,
    required this.kodeTali,
    required this.hargaPerKg,
    required this.beratKotorKg,
    this.penilaianMutu,
  });

  bool get isValidBerat => beratKotorKg > AppConfig.beratKotorMinimumKg;

  double get estimasiPotonganKg => AppConfig.potonganPerKarungKg;

  double get estimasiBersihKg =>
      isValidBerat ? (beratKotorKg - AppConfig.potonganPerKarungKg) : 0.0;

  int get estimasiSubtotal => (estimasiBersihKg * hargaPerKg).round();

  Map<String, dynamic> toRequestJson() {
    final map = <String, dynamic>{
      'kode_tali': kodeTali,
      'harga_per_kg': hargaPerKg,
      'berat_kotor_kg': beratKotorKg,
    };
    if (idLabelKarung != null) {
      map['id_label_karung'] = idLabelKarung;
    }
    if (penilaianMutu != null) {
      map['penilaian_mutu'] = penilaianMutu!.toJson();
    }
    return map;
  }
}

class TransaksiResponse {
  final int idTransaksi;
  final String noNota;
  final String namaBandol;
  final double totalKotorKg;
  final double totalPotonganKg;
  final double totalBersihKg;
  final int totalHarga;

  const TransaksiResponse({
    required this.idTransaksi,
    required this.noNota,
    required this.namaBandol,
    required this.totalKotorKg,
    required this.totalPotonganKg,
    required this.totalBersihKg,
    required this.totalHarga,
  });

  factory TransaksiResponse.fromJson(Map<String, dynamic> json) {
    return TransaksiResponse(
      idTransaksi: AppFormatters.toInt(json['id_transaksi']),
      noNota: (json['no_nota'] ?? '').toString(),
      namaBandol: (json['nama_bandol'] ?? '').toString(),
      totalKotorKg: AppFormatters.toDouble(json['total_kotor_kg']),
      totalPotonganKg: AppFormatters.toDouble(json['total_potongan_kg']),
      totalBersihKg: AppFormatters.toDouble(json['total_bersih_kg']),
      totalHarga: AppFormatters.toInt(json['total_harga']),
    );
  }
}

class NotaPetugas {
  final int? id;
  final String nama;
  final String? shift;

  const NotaPetugas({this.id, required this.nama, this.shift});

  factory NotaPetugas.fromJson(Map<String, dynamic> json) {
    return NotaPetugas(
      id: json['id'] == null ? null : AppFormatters.toInt(json['id']),
      nama: (json['nama'] ?? '-').toString(),
      shift: json['shift']?.toString(),
    );
  }
}

class NotaBandol {
  final int? id;
  final String barcodeId;
  final String namaBandol;
  final String? noHp;
  final String? asalDaerah;

  const NotaBandol({
    this.id,
    required this.barcodeId,
    required this.namaBandol,
    this.noHp,
    this.asalDaerah,
  });

  factory NotaBandol.fromJson(Map<String, dynamic> json) {
    return NotaBandol(
      id: json['id'] == null ? null : AppFormatters.toInt(json['id']),
      barcodeId: (json['barcode_id'] ?? '-').toString(),
      namaBandol: (json['nama_bandol'] ?? '-').toString(),
      noHp: json['no_hp']?.toString(),
      asalDaerah: json['asal_daerah']?.toString(),
    );
  }
}

class NotaItem {
  final int no;
  final int idDetail;
  final String kodeTali;
  final String namaGrade;
  final int hargaPerKg;
  final double beratKotorKg;
  final double potonganKg;
  final double beratBersihKg;
  final int subtotal;

  const NotaItem({
    required this.no,
    required this.idDetail,
    required this.kodeTali,
    required this.namaGrade,
    required this.hargaPerKg,
    required this.beratKotorKg,
    required this.potonganKg,
    required this.beratBersihKg,
    required this.subtotal,
  });

  factory NotaItem.fromJson(Map<String, dynamic> json) {
    return NotaItem(
      no: AppFormatters.toInt(json['no']),
      idDetail: AppFormatters.toInt(json['id_detail']),
      kodeTali: (json['kode_tali'] ?? '').toString(),
      namaGrade: (json['nama_grade'] ?? '').toString(),
      hargaPerKg: AppFormatters.toInt(json['harga_per_kg']),
      beratKotorKg: AppFormatters.toDouble(json['berat_kotor_kg']),
      potonganKg: AppFormatters.toDouble(json['potongan_kg']),
      beratBersihKg: AppFormatters.toDouble(json['berat_bersih_kg']),
      subtotal: AppFormatters.toInt(json['subtotal']),
    );
  }
}

class NotaRingkasan {
  final int jumlahKarung;
  final double totalKotorKg;
  final double totalPotonganKg;
  final double totalBersihKg;
  final int totalHarga;

  const NotaRingkasan({
    required this.jumlahKarung,
    required this.totalKotorKg,
    required this.totalPotonganKg,
    required this.totalBersihKg,
    required this.totalHarga,
  });

  factory NotaRingkasan.fromJson(Map<String, dynamic> json) {
    return NotaRingkasan(
      jumlahKarung: AppFormatters.toInt(json['jumlah_karung']),
      totalKotorKg: AppFormatters.toDouble(json['total_kotor_kg']),
      totalPotonganKg: AppFormatters.toDouble(json['total_potongan_kg']),
      totalBersihKg: AppFormatters.toDouble(json['total_bersih_kg']),
      totalHarga: AppFormatters.toInt(json['total_harga']),
    );
  }
}

class NotaTransaksi {
  final int idTransaksi;
  final String noNota;
  final String namaGudang;
  final String tanggalWaktu;
  final String tanggalCetak;
  final NotaPetugas petugas;
  final NotaBandol bandol;
  final List<NotaItem> items;
  final NotaRingkasan ringkasan;

  const NotaTransaksi({
    required this.idTransaksi,
    required this.noNota,
    required this.namaGudang,
    required this.tanggalWaktu,
    required this.tanggalCetak,
    required this.petugas,
    required this.bandol,
    required this.items,
    required this.ringkasan,
  });

  factory NotaTransaksi.fromJson(Map<String, dynamic> json) {
    final itemsRaw = json['items'] as List<dynamic>? ?? const [];
    return NotaTransaksi(
      idTransaksi: AppFormatters.toInt(json['id_transaksi']),
      noNota: (json['no_nota'] ?? '').toString(),
      namaGudang: (json['nama_gudang'] ?? 'Gudang TembakauID').toString(),
      tanggalWaktu: (json['tanggal_waktu'] ?? '').toString(),
      tanggalCetak: (json['tanggal_cetak'] ?? '').toString(),
      petugas: NotaPetugas.fromJson(
        Map<String, dynamic>.from(json['petugas'] as Map? ?? const {}),
      ),
      bandol: NotaBandol.fromJson(
        Map<String, dynamic>.from(json['bandol'] as Map? ?? const {}),
      ),
      items: itemsRaw
          .map((e) => NotaItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      ringkasan: NotaRingkasan.fromJson(
        Map<String, dynamic>.from(json['ringkasan'] as Map? ?? const {}),
      ),
    );
  }
}
