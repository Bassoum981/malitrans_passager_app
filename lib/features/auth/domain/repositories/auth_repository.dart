import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mali_trans_passager_app/core/network/dio_client.dart';
import 'package:mali_trans_passager_app/core/storage/passager_storage.dart';
import 'package:mali_trans_passager_app/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:mali_trans_passager_app/features/auth/data/models/passager_model.dart';

final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>((ref) {
  return AuthRemoteDataSource(ref.watch(dioProvider));
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    remote: ref.watch(authRemoteDataSourceProvider),
    storage: ref.watch(passagerStorageProvider),
  );
});

class AuthRepository {
  final AuthRemoteDataSource _remote;
  final PassagerStorage _storage;

  const AuthRepository({
    required AuthRemoteDataSource remote,
    required PassagerStorage storage,
  })  : _remote = remote,
        _storage = storage;

  Future<PassagerModel> login({
    required String email,
    required String motDePasse,
  }) async {
    final result = await _remote.login(
      email: email,
      motDePasse: motDePasse,
    );
    await _storage.saveToken(result.token);
    await _storage.saveUser(result.passager.toJson());
    return result.passager;
  }

  Future<PassagerModel?> restoreSession() async {
    final token = await _storage.getToken();
    if (token == null || token.isEmpty) {
      return null;
    }
    final cachedUser = await _storage.getUser();
    if (cachedUser == null) {
      return null;
    }
    return PassagerModel.fromJson(cachedUser);
  }

  Future<void> logout() async {
    await _storage.clearAll();
  }
}