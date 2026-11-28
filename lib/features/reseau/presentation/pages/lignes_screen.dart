import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mali_trans_passager_app/core/error/api_exception.dart';
import 'package:mali_trans_passager_app/core/theme/app_theme.dart';
import 'package:mali_trans_passager_app/core/ui/components.dart';
import 'package:mali_trans_passager_app/core/ui/page.dart';
import 'package:mali_trans_passager_app/core/utils/format.dart';
import 'package:mali_trans_passager_app/features/reseau/data/models/ligne_models.dart';
import 'package:mali_trans_passager_app/features/reseau/presentation/controllers/reseau_controller.dart';
import 'package:mali_trans_passager_app/features/reseau/presentation/pages/ligne_detail_screen.dart';

/// Lignes du réseau, avec recherche.
class LignesScreen extends ConsumerStatefulWidget {
  const LignesScreen({super.key});

  @override
  ConsumerState<LignesScreen> createState() => _LignesScreenState();
}

class _LignesScreenState extends ConsumerState<LignesScreen> {
  final _recherche = TextEditingController();

  @override
  void dispose() {
    _recherche.dispose();
    super.dispose();
  }

  void _ouvrir(LigneModel ligne) {
    // Navigation hiérarchique : arrive de la droite, retour par glissement du bord.
    Navigator.of(context).push(CupertinoPageRoute(builder: (_) => LigneDetailScreen(ligne: ligne)));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final lignes = ref.watch(lignesProvider);

    return MtPage(
      titre: 'Lignes',
      sousTitre: 'Réseau de Bamako',
      avecBarreOnglets: true,
      onRefresh: () => ref.refresh(lignesProvider.future),
      children: [
        const SizedBox(height: 8),
        Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(color: c.surfaceSecondary, borderRadius: BorderRadius.circular(14)),
          child: Row(
            children: [
              Icon(Icons.search_rounded, color: c.labelSecondary),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _recherche,
                  onChanged: (_) => setState(() {}),
                  textInputAction: TextInputAction.search,
                  style: context.t.bodyLarge,
                  decoration: InputDecoration(
                    hintText: 'Rechercher une ligne ou un quartier',
                    hintStyle: context.t.bodyLarge?.copyWith(color: c.labelTertiary),
                    border: InputBorder.none,
                    isCollapsed: true,
                  ),
                ),
              ),
              if (_recherche.text.isNotEmpty)
                GestureDetector(
                  onTap: () => setState(_recherche.clear),
                  child: Icon(Icons.cancel_rounded, size: 20, color: c.labelTertiary),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ...lignes.when(
          loading: () => [
            const Padding(padding: EdgeInsets.only(top: 80), child: Center(child: CircularProgressIndicator())),
          ],
          error: (e, _) => [
            EtatVide(
              icone: Icons.wifi_off_rounded,
              titre: 'Lignes indisponibles',
              message: ApiException.from(e).message,
              action: 'Réessayer',
              onAction: () => ref.invalidate(lignesProvider),
            ),
          ],
          data: (toutes) {
            final filtrees = toutes.where((l) => l.correspond(_recherche.text)).toList();
            if (filtrees.isEmpty) {
              return [
                EtatVide(
                  icone: Icons.search_off_rounded,
                  titre: toutes.isEmpty ? 'Aucune ligne pour le moment' : 'Aucune ligne trouvée',
                  message: toutes.isEmpty ? null : 'Essayez un numéro (L-2) ou un nom de quartier.',
                ),
              ];
            }
            return [
              Groupe(
                lignes: [
                  for (final l in filtrees)
                    Ligne(
                      libelle: l.nom,
                      sousTitre: [
                        if (l.tarif != null) Format.fcfa(l.tarif!),
                        if (l.nombreArrets > 0) '${l.nombreArrets} arrêts',
                        if (l.distance != null) '${l.distance!.toStringAsFixed(1).replaceAll('.', ',')} km',
                      ].join(' · '),
                      leading: SizedBox(width: 56, child: Align(alignment: Alignment.centerLeft, child: BadgeLigne(l))),
                      chevron: true,
                      onTap: () => _ouvrir(l),
                    ),
                ],
              ),
            ];
          },
        ),
      ],
    );
  }
}

/// Badge du numéro, à la couleur de la ligne.
class BadgeLigne extends StatelessWidget {
  final LigneModel ligne;
  final bool grand;

  const BadgeLigne(this.ligne, {super.key, this.grand = false});

  @override
  Widget build(BuildContext context) {
    final fond = ligne.teinte ?? context.c.primaryFill;
    final texte = fond.computeLuminance() > 0.5 ? AppTheme.slate900 : Colors.white;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: grand ? 14 : 10, vertical: grand ? 8 : 5),
      decoration: BoxDecoration(color: fond, borderRadius: BorderRadius.circular(grand ? 14 : 10)),
      child: Text(
        ligne.numero,
        style: (grand ? context.t.titleLarge : context.t.titleMedium)
            ?.copyWith(color: texte, fontWeight: FontWeight.w800, letterSpacing: 0),
      ),
    );
  }
}
