import 'package:dio/dio.dart';
import 'package:mali_trans_passager_app/core/constants/api_constants.dart';
import 'package:mali_trans_passager_app/core/error/api_exception.dart';
import 'package:mali_trans_passager_app/features/passager/data/models/titre_transport_model.dart';

class TitreRemoteDataSource {
  final Dio _dio;

  const TitreRemoteDataSource(this._dio);

  Future<List<TitreTransportModel>> getTitresByPassager(int passagerId) async {
    try {
      final response = await _dio.get(
        ApiConstants.titresByPassagerEndpoint(passagerId),
      );

      final payload = response.data;
      if (payload == null) {
        return const [];
      }

      final List<dynamic> rawList;
      if (payload is List) {
        rawList = payload;
      } else if (payload is Map<String, dynamic> && payload['data'] is List) {
        rawList = payload['data'] as List<dynamic>;
      } else {
        return const [];
      }

      final List<TitreTransportModel> titres = [];
      for (final item in rawList) {
        if (item is Map<String, dynamic>) {
          titres.add(TitreTransportModel.fromJson(item));
        }
      }

      return titres;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404 || e.response?.statusCode == 204) {
        return const [];
      }
      throw _mapDioException(e);
    }
  }

  Future<TitreTransportModel> souscrireOuRenouveler({
    required int passagerId,
    required String modePaiement,
    String? referencePaiement,
  }) async {
    try {
      final body = <String, dynamic>{
        'passagerId': passagerId,
        'modePaiement': modePaiement,
      };
      if (referencePaiement != null && referencePaiement.trim().isNotEmpty) {
        body['referencePaiement'] = referencePaiement.trim();
      }

      final response = await _dio.post(
        ApiConstants.souscrireTitreEndpoint,
        data: body,
      );

      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const ApiException(
          message: 'Réponse invalide lors de la souscription du titre.',
        );
      }

      return TitreTransportModel.fromJson(data);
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
          message: 'Délai dépassé lors de la communication avec MaliTrans.',
          statusCode: statusCode,
        );
      case DioExceptionType.connectionError:
        return ApiException(
          message: 'Serveur inaccessible. Vérifie la connexion réseau.',
          statusCode: statusCode,
        );
      default:
        return ApiException(
          message: error.message ?? 'Erreur lors de l’opération sur le titre.',
          statusCode: statusCode,
        );
    }
  }
}