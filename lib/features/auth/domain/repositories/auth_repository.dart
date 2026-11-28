import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mali_trans_passager_app/core/constants/api_constants.dart';
import 'package:mali_trans_passager_app/core/error/api_exception.dart';
import 'package:mali_trans_passager_app/core/network/dio_client.dart';
import 'package:mali_trans_passager_app/core/storage/passager_storage.dart';
import 'package:mali_trans_passager_app/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:mali_trans_passager_app/features/auth/data/models/passager_model.dart';

final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>((ref) {
  return AuthRemoteDataSource(ref.watch(dioProvider));
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(authRemoteDataSourceProvider), ref.watch(passagerStorageProvider));
});

class AuthRepository {
  final AuthRemoteDataSource _remote;
  final PassagerStorage _storage;

  const AuthRepository(this._remote, this._storage);

  Future<PassagerModel> login({required String email, required String motDePasse}) async {
    final result = await _remote.login(email: email, motDePasse: motDePasse);
    if (result.passager.role != ApiConstants.rolePassager) {
      throw const ApiException(
        message: 'Cette application est réservée aux passagers. '
            'Les agents utilisent l’application MaliTrans Contrôle.',
      );
    }
    await _storage.saveToken(result.token);
    // Profil complet (prénom, téléphone…), sans bloquer la connexion si indisponible.
    var passager = result.passager;
    try {
      passager = await _remote.profil(passager.id);
    } catch (_) {}
    await _storage.saveUser(passager.toJson());
    return passager;
  }

  Future<PassagerModel> inscrireEtConnecter(InfosPassager infos) async {
    await _remote.inscrire(infos);
    return login(email: infos.email, motDePasse: infos.motDePasse ?? '');
  }

  Future<PassagerModel?> restoreSession() async {
    final token = await _storage.getToken();
    if (token == null || token.isEmpty) return null;
    final cache = await _storage.getUser();
    return cache == null ? null : PassagerModel.fromJson(cache);
  }

  Future<PassagerModel> modifier(int id, InfosPassager infos) async {
    final p = await _remote.modifier(id, infos);
    await _storage.saveUser(p.toJson());
    return p;
  }

  Future<PassagerModel?> rafraichirProfil(int id) async {
    final p = await _remote.profil(id);
    await _storage.saveUser(p.toJson());
    return p;
  }

  Future<void> supprimer(int id) => _remote.supprimer(id);

  Future<void> logout() => _storage.clearAll();
}
