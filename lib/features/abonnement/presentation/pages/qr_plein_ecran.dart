import 'package:flutter/material.dart';
import 'package:mali_trans_passager_app/core/theme/app_theme.dart';
import 'package:mali_trans_passager_app/core/ui/page.dart';
import 'package:mali_trans_passager_app/core/utils/format.dart';
import 'package:mali_trans_passager_app/features/abonnement/data/models/abonnement_models.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// QR en grand, toujours noir sur blanc, pour une lecture rapide par le receveur.
/// Se ferme en touchant n'importe où ou en glissant vers le bas.
class QrPleinEcran extends StatelessWidget {
  final QrAbonnement qr;
  final String nom;

  const QrPleinEcran({super.key, required this.qr, required this.nom});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    void fermer() => Navigator.of(context).pop();

    return GestureDetector(
      onTap: fermer,
      onVerticalDragEnd: (d) {
        if ((d.primaryVelocity ?? 0) > 300) fermer();
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Stack(
            children: [
              Positioned(
                top: 8,
                left: 8,
                child: Theme(
                  data: AppTheme.lightTheme,
                  child: BoutonBarre(icone: Icons.close_rounded, tooltip: 'Fermer', onPressed: fermer),
                ),
              ),
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(nom, style: t.titleLarge?.copyWith(color: AppTheme.slate900)),
                      const SizedBox(height: 4),
                      Text(
                        qr.codeTitre,
                        style: t.bodyMedium?.copyWith(color: AppTheme.slate500, fontFamily: 'monospace', letterSpacing: 1),
                      ),
                      const SizedBox(height: 28),
                      LayoutBuilder(
                        builder: (context, c) => QrImageView(
                          data: qr.qrCode,
                          version: QrVersions.auto,
                          errorCorrectionLevel: QrErrorCorrectLevel.M,
                          size: c.maxWidth.clamp(200, 380),
                          backgroundColor: Colors.white,
                          padding: EdgeInsets.zero,
                        ),
                      ),
                      const SizedBox(height: 28),
                      Text(
                        'Présentez ce code au receveur',
                        style: t.titleMedium?.copyWith(color: AppTheme.slate900),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Valable jusqu’au ${Format.jourHeure(qr.expiration)}',
                        style: t.bodySmall?.copyWith(color: AppTheme.slate500),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
