import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

final passagerStorageProvider = Provider<PassagerStorage>((ref) => PassagerStorage(const FlutterSecureStorage()));

/// Stockage local : token, profil, et caches pour afficher le QR sans réseau.
class PassagerStorage {
  final FlutterSecureStorage _storage;

  PassagerStorage(this._storage);

  static const _tokenKey = 'malitrans_passager_jwt';
  static const _userKey = 'malitrans_passager_user';
  static const _prefixeCache = 'malitrans_passager_cache_';

  String? _token;
  bool _tokenCharge = false;

  Future<void> saveToken(String token) async {
    _token = token;
    _tokenCharge = true;
    await _storage.write(key: _tokenKey, value: token);
  }

  Future<String?> getToken() async {
    if (!_tokenCharge) {
      _token = await _storage.read(key: _tokenKey);
      _tokenCharge = true;
    }
    return _token;
  }

  Future<void> saveUser(Map<String, dynamic> user) => _storage.write(key: _userKey, value: jsonEncode(user));

  Future<Map<String, dynamic>?> getUser() => _lireJson(_userKey);

  /// Cache JSON générique (titres, QR, lignes…).
  Future<void> ecrireCache(String cle, Object valeur) =>
      _storage.write(key: '$_prefixeCache$cle', value: jsonEncode(valeur));

  Future<dynamic> lireCache(String cle) async {
    final brut = await _storage.read(key: '$_prefixeCache$cle');
    if (brut == null || brut.isEmpty) return null;
    try {
      return jsonDecode(brut);
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> _lireJson(String cle) async {
    final brut = await _storage.read(key: cle);
    if (brut == null || brut.isEmpty) return null;
    final decode = jsonDecode(brut);
    return decode is Map<String, dynamic> ? decode : null;
  }

  Future<void> clearAll() async {
    _token = null;
    _tokenCharge = true;
    await _storage.deleteAll();
  }
}
