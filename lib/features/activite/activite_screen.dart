import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mali_trans_passager_app/core/constants/api_constants.dart';
import 'package:mali_trans_passager_app/core/error/api_exception.dart';
import 'package:mali_trans_passager_app/core/network/dio_client.dart';
import 'package:mali_trans_passager_app/core/theme/app_theme.dart';
import 'package:mali_trans_passager_app/core/ui/components.dart';
import 'package:mali_trans_passager_app/core/ui/page.dart';
import 'package:mali_trans_passager_app/core/utils/format.dart';
import 'package:mali_trans_passager_app/features/abonnement/data/models/abonnement_models.dart';
import 'package:mali_trans_passager_app/features/abonnement/presentation/controllers/abonnement_controller.dart';
import 'package:mali_trans_passager_app/features/auth/presentation/controllers/session_controller.dart';

/// Billet acheté à bord en présentant son compte : `GET /api/billets/passager/{id}`.
class BilletHistorique {
  final String numero;
  final String dateEmission;
  final num montant;
  final String statut;
  final String? ligneNumero;
  final String? ligneNom;

  const BilletHistorique({
    required this.numero,
    required this.dateEmission,
    required this.montant,
    required this.statut,
    this.ligneNumero,
    this.ligneNom,
  });

  factory BilletHistorique.fromJson(Map<String, dynamic> j) => BilletHistorique(
        numero: (j['numeroBillet'] ?? '').toString(),
        dateEmission: (j['dateEmission'] ?? '').toString(),
        montant: parseNum(j['montantPaye']),
        statut: (j['statut'] ?? '').toString(),
        ligneNumero: parseString(j['ligneNumero']),
        ligneNom: parseString(j['ligneNom']),
      );
}

final billetsProvider = FutureProvider.autoDispose<List<BilletHistorique>>((ref) async {
  final passager = await ref.watch(sessionProvider.future);
  if (passager == null) return const [];
  try {
    final r = await ref.watch(dioProvider).get(ApiConstants.billetsEndpoint(passager.id));
    final billets = [for (final e in (r.data as List).whereType<Map<String, dynamic>>()) BilletHistorique.fromJson(e)];
    billets.sort((a, b) => b.dateEmission.compareTo(a.dateEmission));
    return billets;
  } on DioException catch (e) {
    throw ApiException.from(e, parDefaut: 'Impossible de charger vos billets.');
  }
});

/// Historique : abonnements puis billets.
class ActiviteScreen extends ConsumerWidget {
  const ActiviteScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final titres = ref.watch(titresProvider);
    final billets = ref.watch(billetsProvider);

    return MtPage(
      titre: 'Activité',
      sousTitre: 'Abonnements et billets',
      avecBarreOnglets: true,
      onRefresh: () async {
        ref.invalidate(billetsProvider);
        await ref.read(titresProvider.notifier).rafraichir();
      },
      children: [
        const TitreSection('Abonnements'),
        ...titres.when(
          loading: () => [const _Chargement()],
          error: (e, _) => [MessageErreur(ApiException.from(e).message)],
          data: (liste) => liste.isEmpty
              ? [const _Vide('Aucun abonnement pour le moment.')]
              : [
                  Groupe(
                    lignes: [
                      for (final t in [...liste]..sort((a, b) => b.dateDebut.compareTo(a.dateDebut)))
                        _LigneTitre(titre: t),
                    ],
                  ),
                ],
        ),
        const TitreSection('Billets'),
        ...billets.when(
          loading: () => [const _Chargement()],
          error: (e, _) => [MessageErreur(ApiException.from(e).message)],
          data: (liste) => liste.isEmpty
              ? [
                  const _Vide(
                    'Aucun billet rattaché à votre compte. Donnez votre numéro de compte au receveur '
                    'à l’achat pour le retrouver ici.',
                  ),
                ]
              : [
                  Groupe(
                    lignes: [
                      for (final b in liste)
                        Ligne(
                          icone: Icons.confirmation_number_rounded,
                          couleurIcone: b.statut == 'ANNULE' ? context.c.labelTertiary : null,
                          libelle: b.ligneNumero == null ? b.numero : '${b.ligneNumero} · ${b.ligneNom ?? ''}',
                          sousTitre: '${Format.dateHeure(b.dateEmission)}${b.statut == 'ANNULE' ? ' · annulé' : ''}',
                          valeur: Format.fcfa(b.montant),
                        ),
                    ],
                  ),
                ],
        ),
      ],
    );
  }
}

class _LigneTitre extends StatelessWidget {
  final TitreModel titre;

  const _LigneTitre({required this.titre});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final couleur = switch (titre.statut) {
      'ACTIF' => titre.aVenir ? c.tint : c.success,
      'SUSPENDU' => c.danger,
      _ => c.labelTertiary,
    };
    return Ligne(
      icone: Icons.card_membership_rounded,
      couleurIcone: couleur,
      libelle: 'Pass mensuel · ${Format.fcfa(titre.montantPaye)}',
      sousTitre: 'Du ${Format.dateLongue(titre.debut)} au ${Format.dateLongue(titre.fin)}',
      trailing: Pastille(titre.libelleStatut, couleur: couleur),
    );
  }
}

class _Chargement extends StatelessWidget {
  const _Chargement();

  @override
  Widget build(BuildContext context) =>
      const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()));
}

class _Vide extends StatelessWidget {
  final String texte;

  const _Vide(this.texte);

  @override
  Widget build(BuildContext context) => Surface(
        child: Text(texte, style: context.t.bodyMedium?.copyWith(color: context.c.labelSecondary)),
      );
}
