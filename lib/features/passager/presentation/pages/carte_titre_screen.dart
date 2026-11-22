import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mali_trans_passager_app/core/theme/app_theme.dart';
import 'package:mali_trans_passager_app/features/auth/data/models/passager_model.dart';
import 'package:mali_trans_passager_app/features/passager/data/models/titre_transport_model.dart';
import 'package:qr_flutter/qr_flutter.dart';

class CarteTitreScreen extends StatelessWidget {
  final PassagerModel passager;
  final TitreTransportModel? titre;
  final Future<void> Function() onRefresh;
  final VoidCallback? onSouscrireTap;
  final VoidCallback? onLogoutTap;

  const CarteTitreScreen({
    super.key,
    required this.passager,
    required this.titre,
    required this.onRefresh,
    this.onSouscrireTap,
    this.onLogoutTap,
  });

  String _formatFcfa(num montant) {
    final formatter = NumberFormat('#,###', 'fr_FR');
    return '${formatter.format(montant.round()).replaceAll(',', ' ')} FCFA';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isDark ? AppTheme.zinc800 : AppTheme.zinc200;
    final cardBg = isDark ? AppTheme.zinc900 : Colors.white;
    final mutedText = isDark ? AppTheme.zinc400 : AppTheme.zinc500;
    final actif = titre?.estActif ?? false;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Text(
              'MALI',
              style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.1),
            ),
            Text(
              'TRANS',
              style: TextStyle(
                fontWeight: FontWeight.w400,
                letterSpacing: 1.1,
                color: mutedText,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.zinc800 : AppTheme.zinc100,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: borderColor),
              ),
              child: const Text(
                'PASSAGER',
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: onRefresh,
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualiser le titre',
          ),
          if (onLogoutTap != null)
            IconButton(
              onPressed: onLogoutTap,
              icon: const Icon(Icons.logout),
              tooltip: 'Déconnexion',
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // En-tête passager
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderColor),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: isDark ? AppTheme.zinc800 : AppTheme.zinc100,
                    child: Text(
                      passager.nomComplet.isNotEmpty
                          ? passager.nomComplet[0].toUpperCase()
                          : 'P',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          passager.nomComplet,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          passager.email,
                          style: TextStyle(fontSize: 13, color: mutedText),
                        ),
                      ],
                    ),
                  ),
                  if (passager.role.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isDark ? AppTheme.zinc800 : AppTheme.zinc100,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: borderColor),
                      ),
                      child: Text(
                        passager.role.toUpperCase(),
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            if (titre == null) ...[
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  children: [
                    Icon(Icons.qr_code_2, size: 48, color: mutedText),
                    const SizedBox(height: 12),
                    const Text(
                      'Aucun titre actif',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Vous n’avez pas encore de titre de transport actif sur votre compte.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: mutedText),
                    ),
                    if (onSouscrireTap != null) ...[
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: onSouscrireTap,
                          child: const Text('Souscrire à un titre'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ] else ...[
              // Carte du titre + QR Code
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'ABONNEMENT PASSAGER',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.0,
                            color: mutedText,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: (actif ? AppTheme.emerald600 : AppTheme.red600)
                                .withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            actif ? 'ACTIF' : titre!.statut.toUpperCase(),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: actif ? AppTheme.emerald600 : AppTheme.red600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      titre!.codeTitre,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppTheme.zinc200),
                        ),
                        child: QrImageView(
                          data: titre!.valeurQr,
                          version: QrVersions.auto,
                          size: 196,
                          backgroundColor: Colors.white,
                          eyeStyle: const QrEyeStyle(
                            eyeShape: QrEyeShape.square,
                            color: AppTheme.zinc950,
                          ),
                          dataModuleStyle: const QrDataModuleStyle(
                            dataModuleShape: QrDataModuleShape.square,
                            color: AppTheme.zinc950,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Présentez ce QR code au contrôleur à bord',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: mutedText),
                    ),
                    const SizedBox(height: 20),
                    const Divider(height: 1),
                    const SizedBox(height: 16),
                    _InfoRow(
                      label: 'Début',
                      value: titre!.dateDebutFormatee,
                    ),
                    const SizedBox(height: 10),
                    _InfoRow(
                      label: 'Expiration',
                      value: titre!.dateFinFormatee,
                    ),
                    const SizedBox(height: 10),
                    _InfoRow(
                      label: 'Montant payé',
                      value: _formatFcfa(titre!.montantPaye),
                    ),
                    if (titre!.modePaiement != null &&
                        titre!.modePaiement!.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      _InfoRow(
                        label: 'Paiement',
                        value: titre!.modePaiement!,
                      ),
                    ],
                    if (!actif && onSouscrireTap != null) ...[
                      const SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: onSouscrireTap,
                        child: const Text('Renouveler le titre'),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final mutedText = isDark ? AppTheme.zinc400 : AppTheme.zinc500;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(fontSize: 13, color: mutedText)),
        Text(
          value,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}