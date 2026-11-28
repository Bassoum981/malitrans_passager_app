import 'package:dio/dio.dart';
import 'package:mali_trans_passager_app/core/constants/api_constants.dart';
import 'package:mali_trans_passager_app/core/error/api_exception.dart';
import 'package:mali_trans_passager_app/features/auth/data/models/passager_model.dart';

class AuthLoginResult {
  final String token;
  final PassagerModel passager;

  const AuthLoginResult({required this.token, required this.passager});
}

/// Champs d'inscription / de modification d'un passager.
class InfosPassager {
  final String email;
  final String nom;
  final String prenom;
  final String telephone;
  final String? adresse;
  final String? motDePasse;

  const InfosPassager({
    required this.email,
    required this.nom,
    required this.prenom,
    required this.telephone,
    this.adresse,
    this.motDePasse,
  });

  Map<String, dynamic> toJson() => {
        'email': email.trim().toLowerCase(),
        'nom': nom.trim(),
        'prenom': prenom.trim(),
        'telephone': telephone.trim(),
        if (adresse != null && adresse!.trim().isNotEmpty) 'adresse': adresse!.trim(),
        if (motDePasse != null && motDePasse!.isNotEmpty) 'motDePasse': motDePasse,
      };
}

class AuthRemoteDataSource {
  final Dio _dio;

  const AuthRemoteDataSource(this._dio);

  Future<AuthLoginResult> login({required String email, required String motDePasse}) async {
    try {
      final r = await _dio.post(
        ApiConstants.loginEndpoint,
        data: {'email': email.trim().toLowerCase(), 'motDePasse': motDePasse},
      );
      final data = r.data as Map<String, dynamic>;
      final token = (data['token'] ?? '').toString();
      if (token.isEmpty) throw const ApiException(message: 'Réponse de connexion invalide.');
      return AuthLoginResult(token: token, passager: PassagerModel.fromJson(data));
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 401) {
        throw const ApiException(message: 'Email ou mot de passe incorrect.', statusCode: 401);
      }
      if (status == 403) {
        throw const ApiException(message: 'Compte suspendu ou inactif.', statusCode: 403);
      }
      throw ApiException.from(e, parDefaut: 'Connexion impossible.');
    }
  }

  Future<void> inscrire(InfosPassager infos) async {
    try {
      await _dio.post(ApiConstants.inscriptionEndpoint, data: infos.toJson());
    } on DioException catch (e) {
      throw ApiException.from(e, parDefaut: 'Inscription impossible.');
    }
  }

  Future<PassagerModel> profil(int id) async {
    try {
      final r = await _dio.get(ApiConstants.passagerEndpoint(id));
      return PassagerModel.fromJson(r.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.from(e, parDefaut: 'Impossible de charger votre profil.');
    }
  }

  Future<PassagerModel> modifier(int id, InfosPassager infos) async {
    try {
      final r = await _dio.put(ApiConstants.passagerEndpoint(id), data: infos.toJson());
      return PassagerModel.fromJson(r.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.from(e, parDefaut: 'Modification impossible.');
    }
  }

  Future<void> supprimer(int id) async {
    try {
      await _dio.delete(ApiConstants.passagerEndpoint(id));
    } on DioException catch (e) {
      throw ApiException.from(e, parDefaut: 'Suppression impossible.');
    }
  }
}
