import '../core/network/api_client.dart';
import '../core/network/api_endpoints.dart';
import '../models/beranda_model.dart';

class BerandaService {
  final ApiClient client;

  const BerandaService(this.client);

  Future<BerandaData> fetchBeranda() async {
    try {
      final response = await client.dio.get<Map<String, dynamic>>(
        ApiEndpoints.beranda,
      );
      final body = response.data ?? const {};
      final data = Map<String, dynamic>.from(body['data'] as Map? ?? const {});
      return BerandaData.fromJson(data);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }
}
