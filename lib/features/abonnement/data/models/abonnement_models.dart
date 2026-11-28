import 'package:mali_trans_passager_app/core/utils/format.dart';

/// Abonnement (titre de transport) : `GET /api/titres-transport/passager/{id}`.
class TitreModel {
  final int id;
  final String codeTitre;
  final String dateDebut;
  final String dateFin;
  final num montantPaye;

  /// `ACTIF`, `EXPIRE` ou `SUSPENDU`.
  final String statut;
  final bool valideActuellement;

  const TitreModel({
    required this.id,
    required this.codeTitre,
    required this.dateDebut,
    required this.dateFin,
    required this.montantPaye,
    required this.statut,
    required this.valideActuellement,
  });

  DateTime? get debut => DateTime.tryParse(dateDebut);

  DateTime? get fin => DateTime.tryParse(dateFin);

  /// Renouvellement acheté d'avance : commence à la fin du titre actuel.
  bool get aVenir => statut == 'ACTIF' && !valideActuellement && (debut?.isAfter(DateTime.now()) ?? false);

  int get joursRestants {
    final f = fin;
    if (f == null) return 0;
    final reste = f.difference(DateTime.now());
    return reste.isNegative ? 0 : (reste.inHours / 24).ceil();
  }

  /// Part de la période déjà écoulée (0 → 1).
  double get progression {
    final d = debut, f = fin;
    if (d == null || f == null) return 0;
    final total = f.difference(d).inSeconds;
    if (total <= 0) return 1;
    return (DateTime.now().difference(d).inSeconds / total).clamp(0.0, 1.0);
  }

  String get libelleStatut => switch (statut) {
        'ACTIF' => aVenir ? 'À venir' : 'Actif',
        'EXPIRE' => 'Expiré',
        'SUSPENDU' => 'Suspendu',
        _ => statut,
      };

  factory TitreModel.fromJson(Map<String, dynamic> j) => TitreModel(
        id: parseInt(j['id']) ?? 0,
        codeTitre: (j['codeTitre'] ?? '').toString(),
        dateDebut: (j['dateDebut'] ?? '').toString(),
        dateFin: (j['dateFin'] ?? '').toString(),
        montantPaye: parseNum(j['montantPaye']),
        statut: (j['statut'] ?? '').toString(),
        valideActuellement: j['valideActuellement'] == true,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'codeTitre': codeTitre,
        'dateDebut': dateDebut,
        'dateFin': dateFin,
        'montantPaye': montantPaye,
        'statut': statut,
        'valideActuellement': valideActuellement,
      };
}

/// QR signé de l'abonnement (format MT1), valable 48 h :
/// `GET /api/titres-transport/{code}/qr`.
class QrAbonnement {
  final String codeTitre;
  final String qrCode;
  final String expireLe;
  final String recuLe;

  const QrAbonnement({required this.codeTitre, required this.qrCode, required this.expireLe, required this.recuLe});

  DateTime? get expiration => DateTime.tryParse(expireLe);

  bool get expire => expiration != null && DateTime.now().isAfter(expiration!);

  /// À rafraîchir dès que possible (moins de 24 h de validité).
  bool get bientotExpire =>
      expiration != null && expiration!.difference(DateTime.now()) < const Duration(hours: 24);

  factory QrAbonnement.fromJson(Map<String, dynamic> j) => QrAbonnement(
        codeTitre: (j['codeTitre'] ?? '').toString(),
        qrCode: (j['qrCode'] ?? '').toString(),
        expireLe: (j['expireLe'] ?? '').toString(),
        recuLe: (j['recuLe'] ?? '').toString(),
      );

  Map<String, dynamic> toJson() => {'codeTitre': codeTitre, 'qrCode': qrCode, 'expireLe': expireLe, 'recuLe': recuLe};
}

/// Offre d'abonnement en vente en agence.
class OffreModel {
  final String libelle;
  final num prix;
  final int dureeJours;

  const OffreModel({required this.libelle, required this.prix, required this.dureeJours});

  factory OffreModel.fromJson(Map<String, dynamic> j) => OffreModel(
        libelle: (j['libelle'] ?? 'Abonnement').toString(),
        prix: parseNum(j['prix']),
        dureeJours: parseInt(j['dureeJours']) ?? 30,
      );
}
