import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

typedef JsonMap = Map<String, dynamic>;

class PassagerStorage {
  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static const String _tokenKey = 'malitrans_passager_jwt';
  static const String _userKey = 'malitrans_passager_user';
  static const String _titreKey = 'malitrans_passager_titre_cache';

  Future<void> saveToken(String token) async {
    await _storage.write(key: _tokenKey, value: token);
  }

  Future<String?> getToken() async {
    return _storage.read(key: _tokenKey);
  }

  Future<void> saveUser(JsonMap user) async {
    await _storage.write(key: _userKey, value: jsonEncode(user));
  }

  Future<JsonMap?> getUser() async {
    final String? raw = await _storage.read(key: _userKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }
    return jsonDecode(raw) as JsonMap;
  }

  Future<void> cacheTitre(JsonMap titre) async {
    await _storage.write(key: _titreKey, value: jsonEncode(titre));
  }

  Future<JsonMap?> getCachedTitre() async {
    final String? raw = await _storage.read(key: _titreKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }
    return jsonDecode(raw) as JsonMap;
  }

  Future<void> clearAll() async {
    await _storage.deleteAll();
  }
}