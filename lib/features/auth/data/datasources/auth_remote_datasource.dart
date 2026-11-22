import 'package:dio/dio.dart';
import 'package:mali_trans_passager_app/core/constants/api_constants.dart';
import 'package:mali_trans_passager_app/core/error/api_exception.dart';
import 'package:mali_trans_passager_app/features/auth/data/models/passager_model.dart';

class AuthLoginResult {
  final String token;
  final PassagerModel passager;

  const AuthLoginResult({
    required this.token,
    required this.passager,
  });
}

class AuthRemoteDataSource {
  final Dio _dio;

  const AuthRemoteDataSource(this._dio);

  Future<AuthLoginResult> login({
    required String email,
    required String motDePasse,
  }) async {
    try {
      final response = await _dio.post(
        ApiConstants.loginEndpoint,
        data: {
          'email': email.trim().toLowerCase(),
          'motDePasse': motDePasse,
        },
      );

      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const ApiException(
          message: 'Format de réponse invalide reçu du serveur.',
        );
      }

      final token = (data['token'] ?? data['accessToken'] ?? '') as String;
      if (token.isEmpty) {
        throw const ApiException(
          message: 'Token JWT absent dans la réponse du serveur.',
        );
      }

      final passager = PassagerModel.fromJson(data);
      return AuthLoginResult(token: token, passager: passager);
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  ApiException _mapDioException(DioException error) {
    final statusCode = error.response?.statusCode;
    final body = error.response?.data;

    if (body is Map<String, dynamic>) {
      final fieldErrors = body['errors'] ?? body['fieldErrors'];
      if (fieldErrors is Map<String, dynamic> && fieldErrors.isNotEmpty) {
        final details = fieldErrors.entries
            .map((e) => '${e.key}: ${e.value}')
            .join(' • ');
        return ApiException(message: details, statusCode: statusCode);
      }
      if (fieldErrors is List && fieldErrors.isNotEmpty) {
        return ApiException(
          message: fieldErrors.join(' • '),
          statusCode: statusCode,
        );
      }

      final msg = body['message'] ?? body['error'];
      if (msg is String && msg.isNotEmpty) {
        return ApiException(message: msg, statusCode: statusCode);
      }
    }

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return ApiException(
          message: 'Délai dépassé. Vérifie la connexion au serveur MaliTrans.',
          statusCode: statusCode,
        );
      case DioExceptionType.connectionError:
        return ApiException(
          message:
          'Serveur inaccessible. Vérifie ApiConstants.baseUrl et le réseau.',
          statusCode: statusCode,
        );
      default:
        return ApiException(
          message: error.message ?? 'Échec de la connexion.',
          statusCode: statusCode,
        );
    }
  }
}