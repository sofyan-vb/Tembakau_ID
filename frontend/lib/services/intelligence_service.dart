import 'package:dio/dio.dart';

import '../core/network/api_client.dart';
import '../core/network/api_endpoints.dart';
import '../models/dataset_model.dart';
import '../models/spk_model.dart';

class IntelligenceService {
  final ApiClient client;

  const IntelligenceService(this.client);

  Future<BaPrediksiResult> prediksiMutu({
    String? warna,
    String? kekeringan,
    String? ketebalan,
    String? aroma,
    int? c1Warna,
    int? c2Kekeringan,
    int? c3Aroma,
    int? c4Kerapian,
  }) async {
    try {
      final payload = <String, dynamic>{
        'simpan': false,
      };
      if (warna != null) payload['warna'] = warna;
      if (kekeringan != null) payload['kekeringan'] = kekeringan;
      if (ketebalan != null) payload['ketebalan'] = ketebalan;
      if (aroma != null) payload['aroma'] = aroma;
      if (c1Warna != null) payload['c1_warna'] = c1Warna;
      if (c2Kekeringan != null) payload['c2_kekeringan'] = c2Kekeringan;
      if (c3Aroma != null) payload['c3_aroma'] = c3Aroma;
      if (c4Kerapian != null) payload['c4_kerapian'] = c4Kerapian;

      final response = await client.dio.post<Map<String, dynamic>>(
        ApiEndpoints.prediksiMutu,
        data: payload,
      );
      final data = Map<String, dynamic>.from(
        response.data?['data'] as Map? ?? const {},
      );
      return BaPrediksiResult.fromJson(data);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<FuzzyAhpResult> hitungGrade({
    required int c1Warna,
    required int c2Kekeringan,
    required int c3Aroma,
    required int c4Kerapian,
  }) async {
    try {
      final response = await client.dio.post<Map<String, dynamic>>(
        ApiEndpoints.hitungGrade,
        data: {
          'c1_warna': c1Warna,
          'c2_kekeringan': c2Kekeringan,
          'c3_aroma': c3Aroma,
          'c4_kerapian': c4Kerapian,
          'simpan': false,
        },
      );
      final data = Map<String, dynamic>.from(
        response.data?['data'] as Map? ?? const {},
      );
      return FuzzyAhpResult.fromJson(data);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<DatasetExportResponse> exportJson() async {
    try {
      final response = await client.dio.get<Map<String, dynamic>>(
        ApiEndpoints.exportDataset,
        queryParameters: {'format': 'json'},
      );
      return DatasetExportResponse.fromJson(response.data ?? const {});
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<String> exportCsvString() async {
    try {
      final response = await client.dio.get<String>(
        ApiEndpoints.exportDataset,
        queryParameters: {'format': 'csv'},
        options: Options(responseType: ResponseType.plain),
      );
      return response.data ?? '';
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }
}
