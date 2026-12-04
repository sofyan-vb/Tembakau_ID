import '../core/network/api_client.dart';
import '../core/network/api_endpoints.dart';
import '../models/user_model.dart';

class AuthService {
  final ApiClient client;

  const AuthService(this.client);

  Future<AuthLoginResponse> login({
    required String username,
    required String password,
  }) async {
    try {
      final response = await client.dio.post<Map<String, dynamic>>(
        ApiEndpoints.login,
        data: {
          'username': username.trim(),
          'password': password,
        },
      );
      final body = response.data ?? const {};
      final data = Map<String, dynamic>.from(body['data'] as Map? ?? const {});
      return AuthLoginResponse.fromJson(data);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<UserModel> me() async {
    try {
      final response = await client.dio.get<Map<String, dynamic>>(
        ApiEndpoints.me,
      );
      final body = response.data ?? const {};
      final data = Map<String, dynamic>.from(body['data'] as Map? ?? const {});
      return UserModel.fromJson(data);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }

  Future<void> logout() async {
    try {
      await client.dio.post<Map<String, dynamic>>(ApiEndpoints.logout);
    } catch (_) {
      // Tetap lanjut hapus sesi lokal meski token sudah kedaluwarsa di server.
    }
  }

  Future<UserModel> updateProfilePhoto(String? fotoProfil) async {
    try {
      final response = await client.dio.post<Map<String, dynamic>>(
        ApiEndpoints.profilePhoto,
        data: {'foto_profil': fotoProfil},
      );
      final body = response.data ?? const {};
      final data = Map<String, dynamic>.from(body['data'] as Map? ?? const {});
      return UserModel.fromJson(data);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }
}
