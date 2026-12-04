import 'package:flutter/foundation.dart';

class AppConfig {
  static const String appName = 'TembakauID';
  static const String appSubtitle = 'Traseabilitas & Pos Timbang Gudang Tembakau';

  // Aturan bisnis server-side (hanya untuk pratinjau UI; final selalu dikunci di backend)
  static const double potonganPerKarungKg = 2.0;
  static const double beratKotorMinimumKg = 2.0;

  static const String lanWifiBaseUrl = 'http://192.168.1.6:8000/api';
  static const String hotspotAndroidBaseUrl = 'http://192.168.43.1:8000/api';
  static const String localLoopbackBaseUrl = 'http://127.0.0.1:8000/api';
  static const String androidEmulatorBaseUrl = 'http://10.0.2.2:8000/api';

  static String get defaultBaseUrl {
    if (kIsWeb) {
      return localLoopbackBaseUrl;
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return androidEmulatorBaseUrl;
    }
    return localLoopbackBaseUrl;
  }
}
