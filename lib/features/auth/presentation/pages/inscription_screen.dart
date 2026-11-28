import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mali_trans_passager_app/core/error/api_exception.dart';
import 'package:mali_trans_passager_app/core/theme/app_theme.dart';
import 'package:mali_trans_passager_app/core/ui/components.dart';
import 'package:mali_trans_passager_app/core/ui/formulaire.dart';
import 'package:mali_trans_passager_app/core/ui/page.dart';
import 'package:mali_trans_passager_app/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:mali_trans_passager_app/features/auth/presentation/controllers/session_controller.dart';

/// Création de compte. L'app se connecte ensuite automatiquement.
class InscriptionScreen extends ConsumerStatefulWidget {
  const InscriptionScreen({super.key});

  @override
  ConsumerState<InscriptionScreen> createState() => _InscriptionScreenState();
}

class _InscriptionScreenState extends ConsumerState<InscriptionScreen> {
  final _prenom = TextEditingController();
  final _nom = TextEditingController();
  final _telephone = TextEditingController(text: '+223 ');
  final _email = TextEditingController();
  final _motDePasse = TextEditingController();
  bool _chargement = false;
  String? _erreur;

  @override
  void dispose() {
    for (final c in [_prenom, _nom, _telephone, _email, _motDePasse]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _inscrire() async {
    final invalide = Valider.requis(_prenom.text, 'votre prénom') ??
        Valider.requis(_nom.text, 'votre nom') ??
        (_telephone.text.replaceAll(RegExp(r'[^0-9]'), '').length < 8
            ? 'Saisissez votre numéro de téléphone.'
            : null) ??
        Valider.email(_email.text) ??
        Valider.motDePasse(_motDePasse.text);
    if (invalide != null) {
      HapticFeedback.heavyImpact();
      setState(() => _erreur = invalide);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    try {
      await ref.read(sessionProvider.notifier).inscrire(InfosPassager(
            email: _email.text,
            nom: _nom.text,
            prenom: _prenom.text,
            telephone: _telephone.text.replaceAll(' ', ''),
            motDePasse: _motDePasse.text,
          ));
      HapticFeedback.mediumImpact();
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      HapticFeedback.heavyImpact();
      setState(() => _erreur = ApiException.from(e).message);
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: MtPage(
        titre: 'Créer un compte',
        sousTitre: 'Gratuit, en moins d’une minute',
        leading: BoutonBarre(
          icone: Icons.close_rounded,
          tooltip: 'Fermer',
          onPressed: () => Navigator.of(context).pop(),
        ),
        children: [
          const SizedBox(height: 8),
          const TitreSection('Identité'),
          ChampsGroupes(
            onValider: _inscrire,
            champs: [
              DefChamp(
                controller: _prenom,
                icone: Icons.person_outline_rounded,
                hint: 'Prénom',
                capitalisation: TextCapitalization.words,
                autofill: const [AutofillHints.givenName],
              ),
              DefChamp(
                controller: _nom,
                icone: Icons.badge_outlined,
                hint: 'Nom',
                capitalisation: TextCapitalization.words,
                autofill: const [AutofillHints.familyName],
              ),
              DefChamp(
                controller: _telephone,
                icone: Icons.phone_outlined,
                hint: 'Téléphone',
                clavier: TextInputType.phone,
                autofill: const [AutofillHints.telephoneNumber],
              ),
            ],
          ),
          const TitreSection('Connexion'),
          ChampsGroupes(
            onValider: _inscrire,
            champs: [
              DefChamp(
                controller: _email,
                icone: Icons.mail_outline_rounded,
                hint: 'Adresse email',
                clavier: TextInputType.emailAddress,
                autofill: const [AutofillHints.email],
              ),
              DefChamp(
                controller: _motDePasse,
                icone: Icons.lock_outline_rounded,
                hint: 'Mot de passe (6 caractères min.)',
                secret: true,
                autofill: const [AutofillHints.newPassword],
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: Text(
              'Votre abonnement s’achète en agence MaliTrans : présentez-vous avec ce compte et votre pièce d’identité.',
              style: context.t.bodySmall,
            ),
          ),
          if (_erreur != null) ...[const SizedBox(height: 16), MessageErreur(_erreur!)],
          const SizedBox(height: 24),
          MtButton(label: 'Créer mon compte', chargement: _chargement, onPressed: _inscrire),
        ],
      ),
    );
  }
}
