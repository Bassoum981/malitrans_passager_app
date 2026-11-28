import 'package:flutter_test/flutter_test.dart';
import 'package:mali_trans_passager_app/features/abonnement/data/models/abonnement_models.dart';
import 'package:mali_trans_passager_app/features/auth/data/models/passager_model.dart';
import 'package:mali_trans_passager_app/features/reseau/data/models/ligne_models.dart';

void main() {
  test('abonnement en cours : jours restants et progression', () {
    final debut = DateTime.now().subtract(const Duration(days: 10));
    final fin = DateTime.now().add(const Duration(days: 20));
    final t = TitreModel.fromJson({
      'codeTitre': 'PASS-1',
      'dateDebut': debut.toIso8601String(),
      'dateFin': fin.toIso8601String(),
      'montantPaye': 5000.0,
      'statut': 'ACTIF',
      'valideActuellement': true,
    });
    expect(t.joursRestants, 20);
    expect(t.progression, closeTo(1 / 3, 0.01));
    expect(t.aVenir, isFalse);
    expect(t.libelleStatut, 'Actif');
  });

  test('renouvellement acheté d’avance : « À venir »', () {
    final t = TitreModel.fromJson({
      'dateDebut': DateTime.now().add(const Duration(days: 5)).toIso8601String(),
      'dateFin': DateTime.now().add(const Duration(days: 35)).toIso8601String(),
      'statut': 'ACTIF',
      'valideActuellement': false,
    });
    expect(t.aVenir, isTrue);
    expect(t.libelleStatut, 'À venir');
  });

  test('QR : expiration et rafraîchissement anticipé', () {
    final bientot = QrAbonnement.fromJson({
      'qrCode': 'MT1|A|…',
      'expireLe': DateTime.now().add(const Duration(hours: 3)).toIso8601String(),
    });
    expect(bientot.expire, isFalse);
    expect(bientot.bientotExpire, isTrue);
    final perime = QrAbonnement.fromJson({
      'expireLe': DateTime.now().subtract(const Duration(minutes: 1)).toIso8601String(),
    });
    expect(perime.expire, isTrue);
  });

  test('ligne : couleur, recherche et arrêts ordonnés', () {
    final d = LigneDetail.fromJson({
      'id': 2,
      'numero': 'L-2',
      'nom': 'Banankabougou - ACI 2000',
      'couleur': '#E8590C',
      'arrets': [
        {'nom': 'ACI 2000', 'ordre': 2},
        {'nom': 'Banankabougou', 'ordre': 1},
      ],
    });
    expect(d.ligne.teinte?.toARGB32(), 0xFFE8590C);
    expect(d.arrets.map((a) => a.nom), ['Banankabougou', 'ACI 2000']);
    expect(d.ligne.correspond('aci'), isTrue);
    expect(d.ligne.correspond('l-1'), isFalse);
  });

  test('passager : initiales', () {
    final p = PassagerModel.fromJson({'id': 6, 'nom': 'Traoré', 'prenom': 'Awa', 'email': 'a@b.ml'});
    expect(p.nomComplet, 'Awa Traoré');
    expect(p.initiales, 'AT');
  });
}
