import 'package:dio/dio.dart';
import 'package:mali_trans_passager_app/core/constants/api_constants.dart';
import 'package:mali_trans_passager_app/core/error/api_exception.dart';
import 'package:mali_trans_passager_app/features/abonnement/data/models/abonnement_models.dart';

class AbonnementRemoteDataSource {
  final Dio _dio;

  const AbonnementRemoteDataSource(this._dio);

  Future<List<TitreModel>> titres(int passagerId) async {
    try {
      final r = await _dio.get(ApiConstants.titresEndpoint(passagerId));
      return [for (final e in (r.data as List).whereType<Map<String, dynamic>>()) TitreModel.fromJson(e)];
    } on DioException catch (e) {
      throw ApiException.from(e, parDefaut: 'Impossible de charger vos abonnements.');
    }
  }

  Future<QrAbonnement> qr(String codeTitre) async {
    try {
      final r = await _dio.get(ApiConstants.qrTitreEndpoint(codeTitre));
      return QrAbonnement.fromJson({
        ...(r.data as Map<String, dynamic>),
        'recuLe': DateTime.now().toIso8601String(),
      });
    } on DioException catch (e) {
      throw ApiException.from(e, parDefaut: 'Impossible de générer le QR code.');
    }
  }

  /// `null` si aucune offre n'est en vente (404).
  Future<OffreModel?> offreActive() async {
    try {
      final r = await _dio.get(ApiConstants.offreActiveEndpoint);
      return OffreModel.fromJson(r.data as Map<String, dynamic>);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      throw ApiException.from(e);
    }
  }
}
