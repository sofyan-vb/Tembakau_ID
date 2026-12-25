class ApiEndpoints {
  static const String status = '/';
  static const String login = '/auth/login';
  static const String logout = '/auth/logout';
  static const String me = '/auth/me';
  static const String profilePhoto = '/auth/profile-photo';

  static const String beranda = '/beranda';
  static const String rekapHarian = '/rekap-harian';
  static const String hppTren = '/bi/hpp-tren';
  static const String profilSaas = '/profil-saas';

  static const String bandol = '/bandol';
  static String bandolScan(String barcodeId) =>
      '/bandol/scan/${Uri.encodeComponent(barcodeId)}';
  static String labelKarungScan(String kodeLabel) =>
      '/label-karung/scan/${Uri.encodeComponent(kodeLabel)}';
  static const String masterGrade = '/master-grade';
  static const String transaksi = '/transaksi';
  static String transaksiDetail(int id) => '/transaksi/$id';
  static String transaksiNota(int id) => '/transaksi/$id/nota';

  static const String prediksiMutu = '/ba/prediksi-mutu';
  static const String hitungGrade = '/spk/hitung-grade';
  static const String exportDataset = '/dataset/export';

  static const String adminOverview = '/admin/overview';
  static const String adminUsers = '/admin/users';
  static String adminUserDetail(int id) => '/admin/users/$id';
  static const String adminSaas = '/admin/saas';
  static String adminMasterGrade(int id) => '/admin/master-grade/$id';
  static const String adminLabels = '/admin/labels';
  static String adminLabelDetail(int id) => '/admin/labels/$id';
}
