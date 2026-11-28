import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mali_trans_passager_app/core/theme/app_theme.dart';
import 'package:mali_trans_passager_app/core/ui/motion.dart';

/// Description d'un champ de formulaire groupé.
class DefChamp {
  final TextEditingController controller;
  final IconData icone;
  final String hint;
  final bool secret;
  final TextInputType? clavier;
  final Iterable<String>? autofill;
  final TextCapitalization capitalisation;
  final List<TextInputFormatter>? formatteurs;

  const DefChamp({
    required this.controller,
    required this.icone,
    required this.hint,
    this.secret = false,
    this.clavier,
    this.autofill,
    this.capitalisation = TextCapitalization.none,
    this.formatteurs,
  });
}

/// Champs réunis dans une seule surface, séparés par un filet (façon Réglages).
/// Entrée passe au champ suivant ; le dernier déclenche [onValider].
class ChampsGroupes extends StatefulWidget {
  final List<DefChamp> champs;
  final VoidCallback onValider;

  const ChampsGroupes({super.key, required this.champs, required this.onValider});

  @override
  State<ChampsGroupes> createState() => _ChampsGroupesState();
}

class _ChampsGroupesState extends State<ChampsGroupes> {
  late final List<FocusNode> _focus = [for (final _ in widget.champs) FocusNode()];
  final Set<int> _visibles = {};

  @override
  void dispose() {
    for (final f in _focus) {
      f.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final enfants = <Widget>[];
    for (var i = 0; i < widget.champs.length; i++) {
      final d = widget.champs[i];
      final dernier = i == widget.champs.length - 1;
      if (i > 0) {
        enfants.add(Padding(
          padding: const EdgeInsets.only(left: 52),
          child: Container(height: 0.6, color: c.separator),
        ));
      }
      enfants.add(SizedBox(
        height: 56,
        child: Row(
          children: [
            const SizedBox(width: 16),
            Icon(d.icone, size: 22, color: c.labelSecondary),
            const SizedBox(width: 14),
            Expanded(
              child: TextField(
                controller: d.controller,
                focusNode: _focus[i],
                obscureText: d.secret && !_visibles.contains(i),
                keyboardType: d.clavier,
                textCapitalization: d.capitalisation,
                inputFormatters: d.formatteurs,
                autofillHints: d.autofill,
                autocorrect: false,
                enableSuggestions: !d.secret,
                textInputAction: dernier ? TextInputAction.go : TextInputAction.next,
                onSubmitted: (_) => dernier ? widget.onValider() : _focus[i + 1].requestFocus(),
                style: context.t.bodyLarge,
                decoration: InputDecoration(
                  hintText: d.hint,
                  hintStyle: context.t.bodyLarge?.copyWith(color: c.labelTertiary),
                  border: InputBorder.none,
                  isCollapsed: true,
                ),
              ),
            ),
            if (d.secret)
              Pressable(
                scale: 0.85,
                onTap: () => setState(() => _visibles.contains(i) ? _visibles.remove(i) : _visibles.add(i)),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Icon(
                    _visibles.contains(i) ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                    size: 20,
                    color: c.labelSecondary,
                  ),
                ),
              )
            else
              const SizedBox(width: 16),
          ],
        ),
      ));
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: ColoredBox(color: c.surface, child: Column(children: enfants)),
    );
  }
}

/// Validation commune des formulaires de compte.
class Valider {
  Valider._();

  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? email(String v) {
    if (v.trim().isEmpty) return 'Saisissez votre adresse email.';
    if (!_email.hasMatch(v.trim())) return "Cette adresse email n'est pas valide.";
    return null;
  }

  static String? requis(String v, String libelle) => v.trim().isEmpty ? 'Saisissez $libelle.' : null;

  static String? motDePasse(String v) =>
      v.length < 6 ? 'Le mot de passe doit contenir au moins 6 caractères.' : null;
}
