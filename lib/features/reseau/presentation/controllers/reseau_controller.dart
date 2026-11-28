import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mali_trans_passager_app/core/constants/api_constants.dart';
import 'package:mali_trans_passager_app/core/error/api_exception.dart';
import 'package:mali_trans_passager_app/core/network/dio_client.dart';
import 'package:mali_trans_passager_app/core/storage/passager_storage.dart';
import 'package:mali_trans_passager_app/core/utils/format.dart';
import 'package:mali_trans_passager_app/features/reseau/data/models/ligne_models.dart';
import 'package:mali_trans_passager_app/features/reseau/data/models/trajet_model.dart';

/// Lignes du réseau. Sans réseau : dernière liste connue.
final lignesProvider = FutureProvider<List<LigneModel>>((ref) async {
  final dio = ref.watch(dioProvider);
  final storage = ref.read(passagerStorageProvider);
  try {
    final r = await dio.get(ApiConstants.lignesEndpoint);
    final lignes = [for (final e in (r.data as List).whereType<Map<String, dynamic>>()) LigneModel.fromJson(e)]
      ..sort((a, b) => a.numero.compareTo(b.numero));
    await storage.ecrireCache('lignes', [for (final l in lignes) l.toJson()]);
    return lignes;
  } on DioException catch (e) {
    final erreur = ApiException.from(e, parDefaut: 'Impossible de charger les lignes.');
    if (!erreur.injoignable) throw erreur;
    final cache = await storage.lireCache('lignes');
    if (cache is! List) throw erreur;
    return [for (final l in cache.whereType<Map<String, dynamic>>()) LigneModel.fromJson(l)];
  }
});

/// Ligne et arrêts ordonnés.
final ligneDetailProvider = FutureProvider.autoDispose.family<LigneDetail, int>((ref, id) async {
  try {
    final r = await ref.watch(dioProvider).get(ApiConstants.ligneEndpoint(id));
    return LigneDetail.fromJson(r.data as Map<String, dynamic>);
  } on DioException catch (e) {
    throw ApiException.from(e, parDefaut: 'Impossible de charger la ligne.');
  }
});

/// Départs du jour à venir sur la ligne, avec l'affluence.
final departsProvider = FutureProvider.autoDispose.family<List<TrajetModel>, int>((ref, ligneId) async {
  try {
    final r = await ref.watch(dioProvider).get(
      ApiConstants.trajetsEndpoint,
      queryParameters: {'ligneId': ligneId, 'date': Format.aujourdhui(), 'aVenir': true},
    );
    return [for (final e in (r.data as List).whereType<Map<String, dynamic>>()) TrajetModel.fromJson(e)];
  } on DioException catch (e) {
    throw ApiException.from(e, parDefaut: 'Impossible de charger les horaires.');
  }
});
