import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mali_trans_passager_app/core/constants/api_constants.dart';
import 'package:mali_trans_passager_app/core/network/reseau.dart';
import 'package:mali_trans_passager_app/core/storage/passager_storage.dart';
import 'package:mali_trans_passager_app/features/auth/presentation/controllers/session_controller.dart';

final dioProvider = Provider<Dio>((ref) {
  final storage = ref.watch(passagerStorageProvider);

  final dio = Dio(
    BaseOptions(
      baseUrl: ApiConstants.baseUrl,
      connectTimeout: const Duration(seconds: 6),
      receiveTimeout: const Duration(seconds: 15),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
    ),
  );

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await storage.getToken();
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onResponse: (response, handler) {
        ref.read(reseauProvider.notifier).serveurJoignable();
        handler.next(response);
      },
      onError: (error, handler) {
        final reseau = ref.read(reseauProvider.notifier);
        if (error.type == DioExceptionType.connectionError ||
            error.type == DioExceptionType.connectionTimeout) {
          reseau.serveurInjoignable();
        } else if (error.response != null) {
          reseau.serveurJoignable();
        }
        // 403 hors connexion / inscription : token expiré ou compte suspendu.
        final path = error.requestOptions.path;
        final public = path == ApiConstants.loginEndpoint || path == ApiConstants.inscriptionEndpoint;
        if (error.response?.statusCode == 403 && !public) {
          ref.read(sessionProvider.notifier).expirer();
        }
        handler.next(error);
      },
    ),
  );

  return dio;
});
