import 'package:dio/dio.dart';

class ApiException implements Exception {
  final int? statusCode;
  final String message;
  final Map<String, dynamic>? errors;

  const ApiException({
    this.statusCode,
    required this.message,
    this.errors,
  });

  @override
  String toString() => message;
}

class ApiClient {
  late final Dio dio;
  final String? Function() getToken;
  final VoidCallback? onUnauthorized;

  ApiClient({
    required String baseUrl,
    required this.getToken,
    this.onUnauthorized,
  }) {
    dio = Dio(
      BaseOptions(
        baseUrl: _normalizeBaseUrl(baseUrl),
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 20),
        headers: const {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final token = getToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          } else {
            options.headers.remove('Authorization');
          }
          handler.next(options);
        },
        onError: (error, handler) {
          if (error.response?.statusCode == 401 &&
              !error.requestOptions.path.endsWith('/auth/login')) {
            onUnauthorized?.call();
          }
          handler.next(error);
        },
      ),
    );
  }

  void updateBaseUrl(String baseUrl) {
    dio.options.baseUrl = _normalizeBaseUrl(baseUrl);
  }

  String get currentBaseUrl => dio.options.baseUrl;

  static String _normalizeBaseUrl(String url) {
    var clean = url.trim();
    while (clean.endsWith('/')) {
      clean = clean.substring(0, clean.length - 1);
    }
    if (clean.isNotEmpty && !clean.endsWith('/api')) {
      final uri = Uri.tryParse(clean);
      if (uri != null && (uri.path.isEmpty || uri.path == '/')) {
        clean = '$clean/api';
      }
    }
    return clean;
  }

  static ApiException parseError(Object error) {
    if (error is ApiException) return error;
    if (error is DioException) {
      final status = error.response?.statusCode;
      final data = error.response?.data;

      if (data is Map<String, dynamic>) {
        final rawErrors = data['errors'];
        final parsedErrors = rawErrors is Map<String, dynamic>
            ? rawErrors
            : null;
        final msg = data['message']?.toString();
        if (msg != null && msg.isNotEmpty) {
          return ApiException(
            statusCode: status,
            message: msg,
            errors: parsedErrors,
          );
        }
      }

      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.receiveTimeout:
        case DioExceptionType.sendTimeout:
          return const ApiException(
            message: 'Koneksi ke server melebihi batas waktu (timeout).',
          );
        case DioExceptionType.connectionError:
          return const ApiException(
            message:
                'Tidak dapat terhubung ke server API. Pastikan backend Laravel berjalan.',
          );
        default:
          return ApiException(
            statusCode: status,
            message: error.message ?? 'Terjadi kesalahan jaringan.',
          );
      }
    }

    return ApiException(message: error.toString());
  }
}

typedef VoidCallback = void Function();
