import 'package:mali_trans_passager_app/core/utils/format.dart';

/// Passager connecté (réponse de connexion, puis profil complet).
class PassagerModel {
  final int id;
  final String email;
  final String nom;
  final String prenom;
  final String nomComplet;
  final String? telephone;
  final String? adresse;
  final String? cni;
  final String role;
  final String statut;

  const PassagerModel({
    required this.id,
    required this.email,
    required this.nomComplet,
    required this.role,
    required this.statut,
    this.nom = '',
    this.prenom = '',
    this.telephone,
    this.adresse,
    this.cni,
  });

  String get initiales {
    final mots = nomComplet.trim().split(RegExp(r'\s+')).where((m) => m.isNotEmpty).toList();
    if (mots.isEmpty) return '?';
    return mots.take(2).map((m) => m[0].toUpperCase()).join();
  }

  String get prenomAffiche => prenom.isNotEmpty ? prenom : nomComplet.split(' ').first;

  factory PassagerModel.fromJson(Map<String, dynamic> json) {
    final nom = (json['nom'] ?? '').toString();
    final prenom = (json['prenom'] ?? '').toString();
    final combine = '$prenom $nom'.trim();
    return PassagerModel(
      id: parseInt(json['id']) ?? 0,
      email: (json['email'] ?? '').toString(),
      nom: nom,
      prenom: prenom,
      nomComplet: (json['nomComplet'] ?? (combine.isNotEmpty ? combine : json['email'] ?? '')).toString(),
      telephone: parseString(json['telephone']),
      adresse: parseString(json['adresse']),
      cni: parseString(json['cni']),
      role: (json['role'] ?? '').toString(),
      statut: (json['statut'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'nom': nom,
        'prenom': prenom,
        'nomComplet': nomComplet,
        'telephone': telephone,
        'adresse': adresse,
        'cni': cni,
        'role': role,
        'statut': statut,
      };
}
