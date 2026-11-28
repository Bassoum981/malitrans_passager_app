import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mali_trans_passager_app/core/error/api_exception.dart';
import 'package:mali_trans_passager_app/core/theme/app_theme.dart';
import 'package:mali_trans_passager_app/core/ui/components.dart';
import 'package:mali_trans_passager_app/core/ui/page.dart';
import 'package:mali_trans_passager_app/core/utils/format.dart';
import 'package:mali_trans_passager_app/features/reseau/data/models/ligne_models.dart';
import 'package:mali_trans_passager_app/features/reseau/data/models/trajet_model.dart';
import 'package:mali_trans_passager_app/features/reseau/presentation/controllers/reseau_controller.dart';
import 'package:mali_trans_passager_app/features/reseau/presentation/pages/lignes_screen.dart';

/// Ligne : tarif, prochains départs du jour (avec affluence), arrêts.
class LigneDetailScreen extends ConsumerWidget {
  final LigneModel ligne;

  const LigneDetailScreen({super.key, required this.ligne});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c;
    final t = context.t;
    final detail = ref.watch(ligneDetailProvider(ligne.id));
    final departs = ref.watch(departsProvider(ligne.id));
    final couleur = ligne.teinte ?? c.tint;

    return Scaffold(
      body: MtPage(
        titre: ligne.numero,
        sousTitre: ligne.nom,
        leading: BoutonBarre(
          icone: Icons.chevron_left_rounded,
          tooltip: 'Retour',
          onPressed: () => Navigator.of(context).pop(),
        ),
        onRefresh: () async {
          ref.invalidate(ligneDetailProvider(ligne.id));
          ref.invalidate(departsProvider(ligne.id));
          await ref.read(departsProvider(ligne.id).future);
        },
        children: [
          const SizedBox(height: 8),
          Surface(
            child: Row(
              children: [
                BadgeLigne(ligne, grand: true),
                const SizedBox(width: 16),
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _Chiffre(valeur: ligne.tarif == null ? '-' : Format.fcfa(ligne.tarif!), libelle: 'le trajet'),
                      _Chiffre(
                        valeur: '${detail.value?.arrets.length ?? ligne.nombreArrets}',
                        libelle: 'arrêts',
                      ),
                      if (ligne.distance != null)
                        _Chiffre(valeur: '${ligne.distance!.round()} km', libelle: 'longueur'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const TitreSection('Prochains départs aujourd’hui'),
          ...departs.when(
            loading: () => [
              const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
            ],
            error: (e, _) => [MessageErreur(ApiException.from(e).message)],
            data: (liste) => liste.isEmpty
                ? [
                    Surface(
                      child: Row(
                        children: [
                          Icon(Icons.nightlight_round, color: c.labelTertiary),
                          const SizedBox(width: 12),
                          Expanded(child: Text('Plus de départ prévu aujourd’hui.', style: t.bodyMedium)),
                        ],
                      ),
                    ),
                  ]
                : [Groupe(lignes: [for (final d in liste) _LigneDepart(depart: d)])],
          ),
          const TitreSection('Arrêts'),
          ...detail.when(
            loading: () => [
              const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
            ],
            error: (e, _) => [MessageErreur(ApiException.from(e).message)],
            data: (d) => d.arrets.isEmpty
                ? [
                    Surface(
                      child: Text('Les arrêts de cette ligne ne sont pas encore renseignés.', style: t.bodyMedium),
                    ),
                  ]
                : [Surface(child: _Frise(arrets: d.arrets, couleur: couleur))],
          ),
        ],
      ),
    );
  }
}

class _Chiffre extends StatelessWidget {
  final String valeur;
  final String libelle;

  const _Chiffre({required this.valeur, required this.libelle});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(valeur, style: context.t.titleMedium?.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
        Text(libelle, style: context.t.bodySmall),
      ],
    );
  }
}

/// Un départ : heure, statut, affluence (indicative).
class _LigneDepart extends StatelessWidget {
  final TrajetModel depart;

  const _LigneDepart({required this.depart});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    final taux = depart.capaciteTotale == 0 ? 0.0 : (depart.montees / depart.capaciteTotale).clamp(0.0, 1.0);
    final (libelle, couleur) = depart.surcharge || taux >= 0.85
        ? ('Bondé', c.danger)
        : taux >= 0.5
            ? ('Affluence moyenne', c.warning)
            : ('Peu de monde', c.success);
    final enCours = depart.statut == 'EN_COURS';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          SizedBox(
            width: 64,
            child: Text(
              Format.heure(depart.heureDebut),
              style: t.titleLarge?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(width: 8, height: 8, decoration: BoxDecoration(color: couleur, shape: BoxShape.circle)),
                    const SizedBox(width: 6),
                    Text(libelle, style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'Arrivée ${Format.heure(depart.heureFin)}${depart.bus.isEmpty ? '' : ' · ${depart.bus}'}',
                  style: t.bodySmall,
                ),
              ],
            ),
          ),
          if (enCours) Pastille('En route', couleur: c.success),
          if (depart.statut == 'INTERROMPU') Pastille('Interrompu', couleur: c.danger),
        ],
      ),
    );
  }
}

/// Frise verticale des arrêts, à la couleur de la ligne.
class _Frise extends StatelessWidget {
  final List<ArretModel> arrets;
  final Color couleur;

  const _Frise({required this.arrets, required this.couleur});

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Column(
      children: [
        for (var i = 0; i < arrets.length; i++)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 24,
                  child: Column(
                    children: [
                      Expanded(child: Container(width: 3, color: i == 0 ? Colors.transparent : couleur)),
                      Container(
                        width: i == 0 || i == arrets.length - 1 ? 16 : 12,
                        height: i == 0 || i == arrets.length - 1 ? 16 : 12,
                        decoration: BoxDecoration(
                          color: i == 0 || i == arrets.length - 1 ? couleur : context.c.surface,
                          shape: BoxShape.circle,
                          border: Border.all(color: couleur, width: 3),
                        ),
                      ),
                      Expanded(
                        child: Container(width: 3, color: i == arrets.length - 1 ? Colors.transparent : couleur),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          arrets[i].nom,
                          style: (i == 0 || i == arrets.length - 1 ? t.titleMedium : t.bodyLarge),
                        ),
                        if (arrets[i].lieu.isNotEmpty) Text(arrets[i].lieu, style: t.bodySmall),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
