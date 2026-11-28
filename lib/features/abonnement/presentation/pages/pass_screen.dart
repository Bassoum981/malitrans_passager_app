import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mali_trans_passager_app/core/error/api_exception.dart';
import 'package:mali_trans_passager_app/core/network/reseau.dart';
import 'package:mali_trans_passager_app/core/theme/app_theme.dart';
import 'package:mali_trans_passager_app/core/ui/components.dart';
import 'package:mali_trans_passager_app/core/ui/motion.dart';
import 'package:mali_trans_passager_app/core/ui/page.dart';
import 'package:mali_trans_passager_app/core/utils/format.dart';
import 'package:mali_trans_passager_app/features/abonnement/data/models/abonnement_models.dart';
import 'package:mali_trans_passager_app/features/abonnement/presentation/controllers/abonnement_controller.dart';
import 'package:mali_trans_passager_app/features/abonnement/presentation/pages/qr_plein_ecran.dart';
import 'package:mali_trans_passager_app/features/auth/presentation/controllers/session_controller.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// Écran principal : l'abonnement et son QR, à présenter au contrôleur.
class PassScreen extends ConsumerWidget {
  const PassScreen({super.key});

  Future<void> _actualiser(WidgetRef ref) async {
    await ref.read(titresProvider.notifier).rafraichir();
    await ref.read(qrProvider.notifier).rafraichir();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final passager = ref.watch(sessionProvider).value;
    final titre = ref.watch(titreCourantProvider);
    final prochain = ref.watch(prochainTitreProvider);

    return MtPage(
      titre: 'Mon pass',
      sousTitre: passager == null ? null : 'Bonjour ${passager.prenomAffiche}',
      avecBarreOnglets: true,
      actions: const [_IndicateurHorsLigne(), SizedBox(width: 8)],
      onRefresh: () => _actualiser(ref),
      children: [
        const SizedBox(height: 8),
        ...titre.when(
          loading: () => [
            const Padding(padding: EdgeInsets.only(top: 120), child: Center(child: CircularProgressIndicator())),
          ],
          error: (e, _) => [
            EtatVide(
              icone: Icons.wifi_off_rounded,
              titre: 'Abonnement indisponible',
              message: ApiException.from(e).message,
              action: 'Réessayer',
              onAction: () => ref.invalidate(titresProvider),
            ),
          ],
          data: (t) => t == null
              ? [const _SansAbonnement()]
              : [
                  SpringIn(child: _CartePass(titre: t, nom: passager?.nomComplet ?? '')),
                  const SizedBox(height: 14),
                  const _EtatQr(),
                  if (prochain != null) ...[
                    const TitreSection('Renouvellement'),
                    Groupe(
                      lignes: [
                        Ligne(
                          icone: Icons.event_repeat_rounded,
                          couleurIcone: context.c.success,
                          libelle: 'Prochain abonnement',
                          sousTitre: 'Du ${Format.dateLongue(prochain.debut)} au ${Format.dateLongue(prochain.fin)}',
                        ),
                      ],
                    ),
                  ],
                  const TitreSection('À bord'),
                  const Groupe(
                    lignes: [
                      Ligne(
                        icone: Icons.qr_code_2_rounded,
                        libelle: 'Montrez le QR au receveur',
                        sousTitre: 'Il le scanne à la montée, même sans réseau.',
                      ),
                      Ligne(
                        icone: Icons.screenshot_monitor_rounded,
                        libelle: 'Pas de capture d’écran',
                        sousTitre: 'Le QR change tous les 2 jours et n’est valable qu’une fois par trajet.',
                      ),
                    ],
                  ),
                ],
        ),
      ],
    );
  }
}

/// Carte d'abonnement façon Wallet.
class _CartePass extends ConsumerWidget {
  final TitreModel titre;
  final String nom;

  const _CartePass({required this.titre, required this.nom});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final qr = ref.watch(qrProvider);
    const blanc = Colors.white;
    final blancDiscret = Colors.white.withValues(alpha: 0.7);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0B1F3D), Color(0xFF0A192F), Color(0xFF07263F)],
        ),
        boxShadow: [
          BoxShadow(color: const Color(0xFF0A192F).withValues(alpha: 0.35), blurRadius: 30, offset: const Offset(0, 14)),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.directions_bus_rounded, color: AppTheme.sky400, size: 22),
              const SizedBox(width: 8),
              Text('MALITRANS', style: t.labelSmall?.copyWith(color: blanc, letterSpacing: 1.6, fontWeight: FontWeight.w800)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.emerald500.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  titre.libelleStatut.toUpperCase(),
                  style: t.labelSmall?.copyWith(color: AppTheme.emerald500, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text('Pass mensuel', style: t.titleLarge?.copyWith(color: blanc)),
          Text(nom, style: t.bodyMedium?.copyWith(color: blancDiscret)),
          const SizedBox(height: 20),
          // QR : toucher pour l'agrandir (monte depuis le bas, redescend au même endroit).
          Pressable(
            onTap: qr.value == null
                ? null
                : () {
                    HapticFeedback.selectionClick();
                    Navigator.of(context).push(RouteDepuisLeBas(
                      builder: (_) => QrPleinEcran(qr: qr.value!, nom: nom),
                    ));
                  },
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: blanc, borderRadius: BorderRadius.circular(20)),
              child: AspectRatio(
                aspectRatio: 1,
                child: qr.when(
                  loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.navyBrand)),
                  error: (e, _) => Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'QR indisponible\n${ApiException.from(e).message}',
                        textAlign: TextAlign.center,
                        style: t.bodyMedium?.copyWith(color: AppTheme.slate500),
                      ),
                    ),
                  ),
                  data: (q) => q == null
                      ? const SizedBox.shrink()
                      : Opacity(
                          // Un QR périmé est estompé : il sera refusé hors ligne.
                          opacity: q.expire ? 0.25 : 1,
                          child: QrImageView(
                            data: q.qrCode,
                            version: QrVersions.auto,
                            errorCorrectionLevel: QrErrorCorrectLevel.M,
                            backgroundColor: blanc,
                            padding: EdgeInsets.zero,
                          ),
                        ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            titre.codeTitre,
            textAlign: TextAlign.center,
            style: t.bodyMedium?.copyWith(color: blancDiscret, fontFamily: 'monospace', letterSpacing: 1),
          ),
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Valable jusqu’au', style: t.bodySmall?.copyWith(color: blancDiscret)),
                    Text(Format.dateLongue(titre.fin), style: t.titleMedium?.copyWith(color: blanc)),
                  ],
                ),
              ),
              Text(
                '${titre.joursRestants} j',
                style: t.headlineSmall?.copyWith(color: blanc, fontFeatures: const [FontFeature.tabularFigures()]),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: 1 - titre.progression,
              minHeight: 5,
              backgroundColor: Colors.white.withValues(alpha: 0.15),
              color: titre.joursRestants <= 3 ? AppTheme.amber500 : AppTheme.sky400,
            ),
          ),
        ],
      ),
    );
  }
}

/// Fraîcheur du QR : valable jusqu'à quand, et que faire s'il est périmé.
class _EtatQr extends ConsumerWidget {
  const _EtatQr();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c;
    final qr = ref.watch(qrProvider).value;
    if (qr == null) return const SizedBox.shrink();

    if (qr.expire) {
      return const MessageErreur(
        'QR code périmé : connectez-vous à internet puis tirez vers le bas pour l’actualiser.',
      );
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.verified_rounded, size: 16, color: qr.bientotExpire ? c.warning : c.success),
        const SizedBox(width: 6),
        Text('QR valable jusqu’au ${Format.jourHeure(qr.expiration)}', style: context.t.bodySmall),
      ],
    );
  }
}

class _SansAbonnement extends ConsumerWidget {
  const _SansAbonnement();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c;
    final t = context.t;
    final offre = ref.watch(offreProvider).value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Surface(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(color: c.tint.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(16)),
                child: Icon(Icons.confirmation_number_rounded, size: 30, color: c.tint),
              ),
              const SizedBox(height: 18),
              Text('Aucun abonnement actif', style: t.titleLarge),
              const SizedBox(height: 6),
              Text(
                'Voyagez sans payer à chaque montée : l’abonnement s’achète en agence MaliTrans, '
                'puis il apparaît ici automatiquement.',
                style: t.bodyMedium?.copyWith(color: c.labelSecondary),
              ),
              if (offre != null) ...[
                const SizedBox(height: 20),
                Text(offre.libelle, style: t.bodySmall),
                const SizedBox(height: 2),
                Text(Format.fcfa(offre.prix), style: t.displaySmall),
                Text('${offre.dureeJours} jours, trajets illimités', style: t.bodySmall),
              ],
            ],
          ),
        ),
        const TitreSection('Comment s’abonner'),
        const Groupe(
          lignes: [
            Ligne(icone: Icons.storefront_rounded, libelle: 'Rendez-vous en agence', sousTitre: 'Auprès d’un caissier MaliTrans.'),
            Ligne(icone: Icons.badge_rounded, libelle: 'Présentez votre pièce d’identité', sousTitre: 'Et l’email de ce compte.'),
            Ligne(icone: Icons.payments_rounded, libelle: 'Payez en espèces', sousTitre: 'Votre pass s’affiche ici dès la validation.'),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          'Sans abonnement, vous pouvez acheter un billet auprès du receveur, à la montée.',
          textAlign: TextAlign.center,
          style: t.bodySmall,
        ),
      ],
    );
  }
}

class _IndicateurHorsLigne extends ConsumerWidget {
  const _IndicateurHorsLigne();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enLigne = ref.watch(reseauProvider);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      child: enLigne ? const SizedBox.shrink() : Pastille('Hors ligne', couleur: context.c.warning),
    );
  }
}
