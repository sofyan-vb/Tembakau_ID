import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/app_config.dart';
import '../core/network/api_client.dart';
import '../core/network/api_endpoints.dart';
import '../core/utils/formatters.dart';
import '../models/transaksi_model.dart';
import '../models/user_model.dart';
import '../services/admin_service.dart';
import '../services/auth_service.dart';
import '../services/beranda_service.dart';
import '../services/intelligence_service.dart';
import '../services/monitoring_service.dart';
import '../services/pos_timbang_service.dart';

class RecentNotaSummary {
  final int idTransaksi;
  final String noNota;
  final String namaBandol;
  final int totalHarga;

  const RecentNotaSummary({
    required this.idTransaksi,
    required this.noNota,
    required this.namaBandol,
    required this.totalHarga,
  });

  Map<String, dynamic> toJson() => {
    'id_transaksi': idTransaksi,
    'no_nota': noNota,
    'nama_bandol': namaBandol,
    'total_harga': totalHarga,
  };

  factory RecentNotaSummary.fromJson(Map<String, dynamic> json) {
    return RecentNotaSummary(
      idTransaksi: (json['id_transaksi'] as num?)?.toInt() ?? 0,
      noNota: (json['no_nota'] ?? '').toString(),
      namaBandol: (json['nama_bandol'] ?? '').toString(),
      totalHarga: (json['total_harga'] as num?)?.toInt() ?? 0,
    );
  }
}

class AuthProvider extends ChangeNotifier {
  static const String _tokenKey = 'tembakauid_token';
  static const String _baseUrlKey = 'tembakauid_base_url';
  static const String _recentNotasKey = 'tembakauid_recent_notas';

  late final ApiClient apiClient;
  late final AuthService authService;
  late final AdminService adminService;
  late final BerandaService berandaService;
  late final PosTimbangService posTimbangService;
  late final MonitoringService monitoringService;
  late final IntelligenceService intelligenceService;

  SharedPreferences? _prefs;
  String? _token;
  String _baseUrl = AppConfig.defaultBaseUrl;
  UserModel? _currentUser;
  bool _isInitialized = false;
  bool _isBusy = false;
  String? _errorMessage;
  List<RecentNotaSummary> _recentNotas = [];
  int _dataVersion = 0;
  Duration _serverUtcOffset = Duration.zero;

  AuthProvider() {
    apiClient = ApiClient(
      baseUrl: _baseUrl,
      getToken: () => _token,
      onUnauthorized: _handleUnauthorized,
    );
    authService = AuthService(apiClient);
    adminService = AdminService(apiClient);
    berandaService = BerandaService(apiClient);
    posTimbangService = PosTimbangService(apiClient);
    monitoringService = MonitoringService(apiClient);
    intelligenceService = IntelligenceService(apiClient);
  }

  bool get isInitialized => _isInitialized;
  bool get isBusy => _isBusy;
  bool get isAuthenticated => _token != null && _currentUser != null;
  UserModel? get currentUser => _currentUser;
  String get baseUrl => _baseUrl;
  String? get errorMessage => _errorMessage;
  List<RecentNotaSummary> get recentNotas => List.unmodifiable(_recentNotas);
  int get dataVersion => _dataVersion;

  @visibleForTesting
  void setTestUser(UserModel user) {
    _currentUser = user;
    _token = 'test-token';
    notifyListeners();
  }

  DateTime get currentWibTime =>
      AppFormatters.toWib(DateTime.now().toUtc().add(_serverUtcOffset));

  Future<void> syncServerTime() async {
    try {
      final response = await apiClient.dio.get<Map<String, dynamic>>(
        ApiEndpoints.status,
      );
      final serverIso = response.data?['server_time']?.toString();
      if (serverIso != null && serverIso.isNotEmpty) {
        final serverUtc = DateTime.parse(serverIso).toUtc();
        _serverUtcOffset = serverUtc.difference(DateTime.now().toUtc());
        notifyListeners();
      }
    } catch (_) {
      // Abaikan jika offline; tetap gunakan jam perangkat (UTC+7).
    }
  }

  void notifyDataChanged() {
    _dataVersion++;
    notifyListeners();
  }

  Future<UserModel> updateOwnProfilePhoto(String? fotoProfil) async {
    final updated = await authService.updateProfilePhoto(fotoProfil);
    _currentUser = updated;
    _dataVersion++;
    notifyListeners();
    return updated;
  }

  Future<void> refreshCurrentUser() async {
    try {
      _currentUser = await authService.me();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> initialize() async {
    if (_isInitialized) return;

    _prefs = await SharedPreferences.getInstance();
    final savedUrl = _prefs?.getString(_baseUrlKey);
    if (savedUrl != null && savedUrl.trim().isNotEmpty) {
      apiClient.updateBaseUrl(savedUrl);
      _baseUrl = apiClient.currentBaseUrl;
    }

    _loadRecentNotas();

    final savedToken = _prefs?.getString(_tokenKey);
    if (savedToken != null && savedToken.isNotEmpty) {
      _token = savedToken;
      try {
        _currentUser = await authService.me();
      } catch (_) {
        _token = null;
        _currentUser = null;
        await _prefs?.remove(_tokenKey);
      }
    }

    _isInitialized = true;
    notifyListeners();
    syncServerTime();
  }

  Future<void> updateBaseUrl(String newUrl) async {
    final trimmed = newUrl.trim();
    if (trimmed.isEmpty) return;
    apiClient.updateBaseUrl(trimmed);
    _baseUrl = apiClient.currentBaseUrl;
    await _prefs?.setString(_baseUrlKey, _baseUrl);
    notifyListeners();
    syncServerTime();
  }

  Future<bool> login({
    required String username,
    required String password,
  }) async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await authService.login(
        username: username,
        password: password,
      );
      _token = result.token;
      _currentUser = result.user;
      await _prefs?.setString(_tokenKey, result.token);
      _isBusy = false;
      notifyListeners();
      syncServerTime();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = e.toString();
    }

    _isBusy = false;
    notifyListeners();
    return false;
  }

  Future<void> logout() async {
    _isBusy = true;
    notifyListeners();

    await authService.logout();
    _token = null;
    _currentUser = null;
    _errorMessage = null;
    await _prefs?.remove(_tokenKey);

    _isBusy = false;
    notifyListeners();
  }

  Future<void> recordRecentNota(TransaksiResponse tx) async {
    final item = RecentNotaSummary(
      idTransaksi: tx.idTransaksi,
      noNota: tx.noNota,
      namaBandol: tx.namaBandol,
      totalHarga: tx.totalHarga,
    );
    _recentNotas = [
      item,
      ..._recentNotas.where((e) => e.idTransaksi != tx.idTransaksi),
    ].take(10).toList();
    await _prefs?.setString(
      _recentNotasKey,
      jsonEncode(_recentNotas.map((e) => e.toJson()).toList()),
    );
    _dataVersion++;
    notifyListeners();
  }

  Future<void> removeRecentNota(int idTransaksi) async {
    _recentNotas = _recentNotas
        .where((e) => e.idTransaksi != idTransaksi)
        .toList();
    await _prefs?.setString(
      _recentNotasKey,
      jsonEncode(_recentNotas.map((e) => e.toJson()).toList()),
    );
    _dataVersion++;
    notifyListeners();
  }

  void _loadRecentNotas() {
    final raw = _prefs?.getString(_recentNotasKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      _recentNotas = decoded
          .map(
            (e) => RecentNotaSummary.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .where((e) => e.idTransaksi > 0)
          .toList();
    } catch (_) {
      _recentNotas = [];
    }
  }

  void _handleUnauthorized() {
    if (_token == null && _currentUser == null) return;
    _token = null;
    _currentUser = null;
    _prefs?.remove(_tokenKey);
    notifyListeners();
  }
}
