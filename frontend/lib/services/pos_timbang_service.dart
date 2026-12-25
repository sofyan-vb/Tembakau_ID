import '../core/network/api_client.dart';
import '../core/network/api_endpoints.dart';
import '../models/label_karung_model.dart';
import '../models/master_grade_model.dart';
import '../models/mitra_bandol_model.dart';
import '../models/transaksi_model.dart';

class PosTimbangService {
  final ApiClient client;

  const PosTimbangService(this.client);

  Future<List<MitraBandol>> fetchBandol({String? query}) async {
    try {
      final response = await client.dio.get<Map<String, dynamic>>(
        ApiEndpoints.bandol,
        queryParameters: query != null && query.trim().isNotEmpty
            ? {'q': query.trim()}
            : null,
      );
      final rows = response.data?['data'] as List<dynamic>? ?? const [];
      return rows
          .map((e) => MitraBandol.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<MitraBandol> scanBandol(String barcodeId) async {
    try {
      final response = await client.dio.get<Map<String, dynamic>>(
        ApiEndpoints.bandolScan(barcodeId.trim()),
      );
      final data = Map<String, dynamic>.from(
        response.data?['data'] as Map? ?? const {},
      );
      return MitraBandol.fromJson(data);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<LabelKarungItem> scanLabelKarung(String kodeLabel) async {
    try {
      final response = await client.dio.get<Map<String, dynamic>>(
        ApiEndpoints.labelKarungScan(kodeLabel.trim()),
      );
      final data = Map<String, dynamic>.from(
        response.data?['data'] as Map? ?? const {},
      );
      return LabelKarungItem.fromJson(data);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<MitraBandol> createBandol({
    required String namaBandol,
    String? noHp,
    String? asalDaerah,
    String? barcodeId,
  }) async {
    try {
      final response = await client.dio.post<Map<String, dynamic>>(
        ApiEndpoints.bandol,
        data: {
          'nama_bandol': namaBandol.trim(),
          'no_hp': noHp?.trim().isEmpty == true ? null : noHp?.trim(),
          'asal_daerah': asalDaerah?.trim().isEmpty == true
              ? null
              : asalDaerah?.trim(),
          'barcode_id': barcodeId?.trim().isEmpty == true
              ? null
              : barcodeId?.trim(),
        },
      );
      final data = Map<String, dynamic>.from(
        response.data?['data'] as Map? ?? const {},
      );
      return MitraBandol.fromJson(data);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<List<MasterGrade>> fetchMasterGrades() async {
    try {
      final response = await client.dio.get<Map<String, dynamic>>(
        ApiEndpoints.masterGrade,
      );
      final rows = response.data?['data'] as List<dynamic>? ?? const [];
      return rows
          .map((e) => MasterGrade.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<TransaksiResponse> submitTransaksi({
    required int idBandol,
    required List<KarungDraftItem> items,
  }) async {
    try {
      final response = await client.dio.post<Map<String, dynamic>>(
        ApiEndpoints.transaksi,
        data: {
          'id_bandol': idBandol,
          'items': items.map((e) => e.toRequestJson()).toList(),
        },
      );
      final data = Map<String, dynamic>.from(
        response.data?['data'] as Map? ?? const {},
      );
      return TransaksiResponse.fromJson(data);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<NotaTransaksi> fetchNota(int idTransaksi) async {
    try {
      final response = await client.dio.get<Map<String, dynamic>>(
        ApiEndpoints.transaksiNota(idTransaksi),
      );
      final data = Map<String, dynamic>.from(
        response.data?['data'] as Map? ?? const {},
      );
      return NotaTransaksi.fromJson(data);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<void> deleteTransaksi(int idTransaksi) async {
    try {
      await client.dio.delete<Map<String, dynamic>>(
        ApiEndpoints.transaksiDetail(idTransaksi),
      );
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }
}
