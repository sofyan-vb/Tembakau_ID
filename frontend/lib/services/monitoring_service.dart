import '../core/network/api_client.dart';
import '../core/network/api_endpoints.dart';
import '../models/profil_saas_model.dart';
import '../models/rekap_model.dart';

class MonitoringService {
  final ApiClient client;

  const MonitoringService(this.client);

  Future<RekapHarianResponse> fetchRekapHarian({String? tanggal}) async {
    try {
      final response = await client.dio.get<Map<String, dynamic>>(
        ApiEndpoints.rekapHarian,
        queryParameters: tanggal != null && tanggal.isNotEmpty
            ? {'tanggal': tanggal}
            : null,
      );
      return RekapHarianResponse.fromJson(response.data ?? const {});
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<HppTrenData> fetchHppTren({
    String? tanggalMulai,
    String? tanggalSelesai,
  }) async {
    try {
      final query = <String, dynamic>{};
      if (tanggalMulai != null && tanggalMulai.isNotEmpty) {
        query['tanggal_mulai'] = tanggalMulai;
      }
      if (tanggalSelesai != null && tanggalSelesai.isNotEmpty) {
        query['tanggal_selesai'] = tanggalSelesai;
      }

      final response = await client.dio.get<Map<String, dynamic>>(
        ApiEndpoints.hppTren,
        queryParameters: query.isEmpty ? null : query,
      );
      final data = Map<String, dynamic>.from(
        response.data?['data'] as Map? ?? const {},
      );
      return HppTrenData.fromJson(data);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<ProfilSaasData> fetchProfilSaas() async {
    try {
      final response = await client.dio.get<Map<String, dynamic>>(
        ApiEndpoints.profilSaas,
      );
      final data = Map<String, dynamic>.from(
        response.data?['data'] as Map? ?? const {},
      );
      return ProfilSaasData.fromJson(data);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }
}
