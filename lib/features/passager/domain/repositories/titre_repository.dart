import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mali_trans_passager_app/core/error/api_exception.dart';
import 'package:mali_trans_passager_app/core/network/dio_client.dart';
import 'package:mali_trans_passager_app/core/storage/passager_storage.dart';
import 'package:mali_trans_passager_app/features/passager/data/datasources/titre_remote_datasource.dart';
import 'package:mali_trans_passager_app/features/passager/data/models/titre_transport_model.dart';

final titreRemoteDataSourceProvider = Provider<TitreRemoteDataSource>((ref) {
  return TitreRemoteDataSource(ref.watch(dioProvider));
});

final titreRepositoryProvider = Provider<TitreRepository>((ref) {
  return TitreRepository(
    remote: ref.watch(titreRemoteDataSourceProvider),
    storage: ref.watch(passagerStorageProvider),
  );
});

class TitreRepository {
  final TitreRemoteDataSource _remote;
  final PassagerStorage _storage;

  const TitreRepository({
    required TitreRemoteDataSource remote,
    required PassagerStorage storage,
  })  : _remote = remote,
        _storage = storage;

  TitreTransportModel? _selectTitreActif(List<TitreTransportModel> titres) {
    if (titres.isEmpty) return null;
    for (final t in titres) {
      if (t.estActif) return t;
    }
    return titres.first;
  }

  Future<TitreTransportModel?> getTitreActif({
    required int passagerId,
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh) {
      final cached = await _storage.getCachedTitre();
      if (cached != null) {
        try {
          return TitreTransportModel.fromJson(cached);
        } catch (_) {
          // Cache ignoré si invalide
        }
      }
    }

    try {
      final titres = await _remote.getTitresByPassager(passagerId);
      final actif = _selectTitreActif(titres);
      if (actif != null) {
        await _storage.cacheTitre(actif.toJson());
      }
      return actif;
    } on ApiException {
      final fallback = await _storage.getCachedTitre();
      if (fallback != null) {
        try {
          return TitreTransportModel.fromJson(fallback);
        } catch (_) {
          // Ignore si le cache est corrompu
        }
      }
      rethrow;
    }
  }

  Future<List<TitreTransportModel>> getHistoriqueTitres(int passagerId) {
    return _remote.getTitresByPassager(passagerId);
  }

  Future<TitreTransportModel> souscrireOuRenouveler({
    required int passagerId,
    required String modePaiement,
    String? referencePaiement,
  }) async {
    final created = await _remote.souscrireOuRenouveler(
      passagerId: passagerId,
      modePaiement: modePaiement,
      referencePaiement: referencePaiement,
    );
    await _storage.cacheTitre(created.toJson());
    return created;
  }
}