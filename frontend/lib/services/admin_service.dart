import '../core/network/api_client.dart';
import '../core/network/api_endpoints.dart';
import '../models/admin_model.dart';
import '../models/label_karung_model.dart';
import '../models/master_grade_model.dart';

class AdminService {
  final ApiClient client;

  const AdminService(this.client);

  Future<AdminOverviewData> fetchOverview() async {
    try {
      final response = await client.dio.get<Map<String, dynamic>>(
        ApiEndpoints.adminOverview,
      );
      final data = Map<String, dynamic>.from(
        response.data?['data'] as Map? ?? const {},
      );
      return AdminOverviewData.fromJson(data);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<List<AdminUserItem>> fetchUsers() async {
    try {
      final response = await client.dio.get<Map<String, dynamic>>(
        ApiEndpoints.adminUsers,
      );
      final rows = response.data?['data'] as List<dynamic>? ?? const [];
      return rows
          .map(
            (e) => AdminUserItem.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList();
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<AdminUserItem> createUser({
    required String nama,
    required String username,
    required String password,
    required String role,
    required String shift,
    bool isActive = true,
    String? fotoProfil,
  }) async {
    try {
      final response = await client.dio.post<Map<String, dynamic>>(
        ApiEndpoints.adminUsers,
        data: {
          'nama': nama.trim(),
          'username': username.trim(),
          'password': password,
          'role': role,
          'shift': shift.trim(),
          'is_active': isActive,
          'foto_profil': ?fotoProfil,
        },
      );
      final data = Map<String, dynamic>.from(
        response.data?['data'] as Map? ?? const {},
      );
      return AdminUserItem.fromJson(data);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<AdminUserItem> updateUser({
    required int id,
    String? nama,
    String? role,
    String? shift,
    bool? isActive,
    String? password,
    String? fotoProfil,
    bool updateFoto = false,
  }) async {
    try {
      final payload = <String, dynamic>{};
      if (nama != null) payload['nama'] = nama.trim();
      if (role != null) payload['role'] = role;
      if (shift != null) payload['shift'] = shift.trim();
      if (isActive != null) payload['is_active'] = isActive;
      if (password != null && password.isNotEmpty) {
        payload['password'] = password;
      }
      if (updateFoto) {
        payload['foto_profil'] = fotoProfil;
      }

      final response = await client.dio.put<Map<String, dynamic>>(
        ApiEndpoints.adminUserDetail(id),
        data: payload,
      );
      final data = Map<String, dynamic>.from(
        response.data?['data'] as Map? ?? const {},
      );
      return AdminUserItem.fromJson(data);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<void> deleteUser(int id) async {
    try {
      await client.dio.delete<Map<String, dynamic>>(
        ApiEndpoints.adminUserDetail(id),
      );
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<void> updateSaas({
    required String namaGudang,
    required String namaPaket,
    required bool statusAktif,
    required int kuotaBarisMaks,
    required String berlakuHingga,
  }) async {
    try {
      await client.dio.put<Map<String, dynamic>>(
        ApiEndpoints.adminSaas,
        data: {
          'nama_gudang': namaGudang.trim(),
          'nama_paket': namaPaket.trim(),
          'status_aktif': statusAktif,
          'kuota_baris_maks': kuotaBarisMaks,
          'berlaku_hingga': berlakuHingga.trim(),
        },
      );
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<MasterGrade> updateMasterGrade({
    required int id,
    required String namaGrade,
    required int hargaPerKg,
    String? keterangan,
  }) async {
    try {
      final response = await client.dio.put<Map<String, dynamic>>(
        ApiEndpoints.adminMasterGrade(id),
        data: {
          'nama_grade': namaGrade.trim(),
          'harga_per_kg': hargaPerKg,
          'keterangan': keterangan?.trim(),
        },
      );
      final data = Map<String, dynamic>.from(
        response.data?['data'] as Map? ?? const {},
      );
      return MasterGrade.fromJson(data);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<List<LabelKarungItem>> fetchLabels({
    String? status,
    String? query,
  }) async {
    try {
      final params = <String, dynamic>{};
      if (status != null && status.isNotEmpty && status != 'ALL') {
        params['status'] = status;
      }
      if (query != null && query.trim().isNotEmpty) {
        params['q'] = query.trim();
      }
      final response = await client.dio.get<Map<String, dynamic>>(
        ApiEndpoints.adminLabels,
        queryParameters: params.isEmpty ? null : params,
      );
      final rows = response.data?['data'] as List<dynamic>? ?? const [];
      return rows
          .map(
            (e) => LabelKarungItem.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList();
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<LabelKarungItem> createLabel({
    required int idBandol,
    required String kodeTali,
    int? hargaPerKg,
    String? kodeLabel,
    int? c1Warna,
    int? c2Kekeringan,
    int? c3Aroma,
    int? c4Kerapian,
    String? catatan,
  }) async {
    try {
      final payload = <String, dynamic>{
        'id_bandol': idBandol,
        'kode_tali': kodeTali,
      };
      if (hargaPerKg != null && hargaPerKg > 0) {
        payload['harga_per_kg'] = hargaPerKg;
      }
      if (kodeLabel != null && kodeLabel.trim().isNotEmpty) {
        payload['kode_label'] = kodeLabel.trim();
      }
      if (c1Warna != null &&
          c2Kekeringan != null &&
          c3Aroma != null &&
          c4Kerapian != null) {
        payload['c1_warna'] = c1Warna;
        payload['c2_kekeringan'] = c2Kekeringan;
        payload['c3_aroma'] = c3Aroma;
        payload['c4_kerapian'] = c4Kerapian;
      }
      if (catatan != null && catatan.trim().isNotEmpty) {
        payload['catatan'] = catatan.trim();
      }

      final response = await client.dio.post<Map<String, dynamic>>(
        ApiEndpoints.adminLabels,
        data: payload,
      );
      final data = Map<String, dynamic>.from(
        response.data?['data'] as Map? ?? const {},
      );
      return LabelKarungItem.fromJson(data);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<void> deleteLabel(int id) async {
    try {
      await client.dio.delete<Map<String, dynamic>>(
        ApiEndpoints.adminLabelDetail(id),
      );
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }
}
