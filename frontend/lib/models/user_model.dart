import '../core/utils/formatters.dart';

class UserModel {
  final int id;
  final String nama;
  final String username;
  final String role;
  final String? shift;
  final bool isActive;
  final String? fotoProfil;

  const UserModel({
    required this.id,
    required this.nama,
    required this.username,
    required this.role,
    this.shift,
    this.isActive = true,
    this.fotoProfil,
  });

  bool get isAdmin => role == 'admin';
  bool get isPemilik => role == 'pemilik';
  bool get isPetugas => role == 'petugas';

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: AppFormatters.toInt(json['id']),
      nama: (json['nama'] ?? '').toString(),
      username: (json['username'] ?? '').toString(),
      role: (json['role'] ?? 'petugas').toString(),
      shift: json['shift']?.toString(),
      isActive: json['is_active'] != false,
      fotoProfil: json['foto_profil']?.toString(),
    );
  }
}

class AuthLoginResponse {
  final String token;
  final String tokenType;
  final UserModel user;

  const AuthLoginResponse({
    required this.token,
    required this.tokenType,
    required this.user,
  });

  factory AuthLoginResponse.fromJson(Map<String, dynamic> json) {
    return AuthLoginResponse(
      token: (json['token'] ?? '').toString(),
      tokenType: (json['token_type'] ?? 'Bearer').toString(),
      user: UserModel.fromJson(
        Map<String, dynamic>.from(json['user'] as Map? ?? const {}),
      ),
    );
  }
}
