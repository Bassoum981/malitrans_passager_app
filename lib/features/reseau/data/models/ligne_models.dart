import 'package:flutter/material.dart';
import 'package:mali_trans_passager_app/core/utils/format.dart';

/// Ligne du réseau : `GET /api/lignes`.
class LigneModel {
  final int id;
  final String numero;
  final String nom;
  final String? couleur;
  final num? distance;
  final num? tarif;
  final int nombreArrets;

  const LigneModel({
    required this.id,
    required this.numero,
    required this.nom,
    this.couleur,
    this.distance,
    this.tarif,
    this.nombreArrets = 0,
  });

  /// Couleur de la ligne (`#1F6FEB`), ou `null` si absente / invalide.
  Color? get teinte {
    final hex = couleur?.replaceFirst('#', '');
    if (hex == null || hex.length != 6) return null;
    final v = int.tryParse(hex, radix: 16);
    return v == null ? null : Color(0xFF000000 | v);
  }

  bool correspond(String recherche) {
    final r = recherche.trim().toLowerCase();
    return r.isEmpty || numero.toLowerCase().contains(r) || nom.toLowerCase().contains(r);
  }

  factory LigneModel.fromJson(Map<String, dynamic> j) => LigneModel(
        id: parseInt(j['id']) ?? 0,
        numero: (j['numero'] ?? '').toString(),
        nom: (j['nom'] ?? '').toString(),
        couleur: parseString(j['couleur']),
        distance: j['distance'] == null ? null : parseNum(j['distance']),
        tarif: j['tarif'] == null ? null : parseNum(j['tarif']),
        nombreArrets: parseInt(j['nombreArrets']) ?? (j['arrets'] is List ? (j['arrets'] as List).length : 0),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'numero': numero,
        'nom': nom,
        'couleur': couleur,
        'distance': distance,
        'tarif': tarif,
        'nombreArrets': nombreArrets,
      };
}

class ArretModel {
  final String nom;
  final int ordre;
  final String? quartier;
  final String? commune;

  const ArretModel({required this.nom, required this.ordre, this.quartier, this.commune});

  String get lieu => [quartier, commune].where((s) => s != null && s.isNotEmpty).join(', ');

  factory ArretModel.fromJson(Map<String, dynamic> j) => ArretModel(
        nom: (j['nom'] ?? '').toString(),
        ordre: parseInt(j['ordre']) ?? 0,
        quartier: parseString(j['quartier']),
        commune: parseString(j['commune']),
      );
}

/// Ligne et ses arrêts ordonnés : `GET /api/lignes/{id}`.
class LigneDetail {
  final LigneModel ligne;
  final List<ArretModel> arrets;

  const LigneDetail(this.ligne, this.arrets);

  factory LigneDetail.fromJson(Map<String, dynamic> j) {
    final arrets = [
      for (final a in (j['arrets'] as List? ?? const []).whereType<Map<String, dynamic>>()) ArretModel.fromJson(a),
    ]..sort((a, b) => a.ordre.compareTo(b.ordre));
    return LigneDetail(LigneModel.fromJson(j), arrets);
  }
}
