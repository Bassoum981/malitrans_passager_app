import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mali_trans_passager_app/core/error/api_exception.dart';
import 'package:mali_trans_passager_app/core/theme/app_theme.dart';
import 'package:mali_trans_passager_app/core/ui/components.dart';
import 'package:mali_trans_passager_app/core/ui/formulaire.dart';
import 'package:mali_trans_passager_app/core/ui/page.dart';
import 'package:mali_trans_passager_app/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:mali_trans_passager_app/features/auth/data/models/passager_model.dart';
import 'package:mali_trans_passager_app/features/auth/presentation/controllers/session_controller.dart';

/// Profil, sécurité, aide et déconnexion.
class CompteScreen extends ConsumerWidget {
  const CompteScreen({super.key});

  void _message(BuildContext context, String texte) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texte)));

  Future<void> _deconnecter(BuildContext context, WidgetRef ref) async {
    final ok = await confirmer(
      context,
      titre: 'Se déconnecter ?',
      message: 'Votre QR ne sera plus affiché sur ce téléphone jusqu’à votre prochaine connexion.',
      action: 'Se déconnecter',
    );
    if (ok) await ref.read(sessionProvider.notifier).logout();
  }

  Future<void> _supprimer(BuildContext context, WidgetRef ref) async {
    final ok = await confirmer(
      context,
      titre: 'Supprimer votre compte ?',
      message: 'Votre compte et vos informations seront supprimés. Cette action est définitive.',
      action: 'Supprimer définitivement',
      destructif: true,
    );
    if (!ok) return;
    try {
      await ref.read(sessionProvider.notifier).supprimerCompte();
    } catch (e) {
      if (context.mounted) _message(context, ApiException.from(e).message);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c;
    final t = context.t;
    final p = ref.watch(sessionProvider).value;
    if (p == null) return const SizedBox.shrink();

    return MtPage(
      titre: 'Compte',
      avecBarreOnglets: true,
      onRefresh: () => ref.read(sessionProvider.notifier).rafraichirProfil().catchError((_) {}),
      children: [
        const SizedBox(height: 8),
        Surface(
          child: Row(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: c.primaryFill,
                child: Text(p.initiales, style: t.titleLarge?.copyWith(color: c.onPrimaryFill)),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.nomComplet, style: t.titleLarge),
                    Text(p.email, style: t.bodySmall),
                    const SizedBox(height: 4),
                    Text('Compte N° ${p.id}', style: t.bodySmall?.copyWith(color: c.tint, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const TitreSection('Informations'),
        Groupe(
          lignes: [
            Ligne(icone: Icons.phone_rounded, libelle: 'Téléphone', valeur: p.telephone ?? '-'),
            Ligne(icone: Icons.home_rounded, libelle: 'Adresse', valeur: (p.adresse?.isEmpty ?? true) ? '-' : p.adresse),
            Ligne(
              icone: Icons.edit_rounded,
              libelle: 'Modifier mes informations',
              chevron: true,
              onTap: () => afficherFeuille<void>(context, builder: (_) => _FeuilleInfos(passager: p)),
            ),
            Ligne(
              icone: Icons.key_rounded,
              libelle: 'Changer le mot de passe',
              chevron: true,
              onTap: () => afficherFeuille<void>(context, builder: (_) => _FeuilleMotDePasse(passager: p)),
            ),
          ],
          pied: 'Donnez votre numéro de compte au receveur lors d’un achat pour retrouver vos billets dans Activité.',
        ),
        const TitreSection('Session'),
        Groupe(
          lignes: [
            Ligne(icone: Icons.logout_rounded, libelle: 'Se déconnecter', onTap: () => _deconnecter(context, ref)),
          ],
        ),
        const SizedBox(height: 24),
        Groupe(
          lignes: [
            Ligne(
              icone: Icons.delete_forever_rounded,
              libelle: 'Supprimer mon compte',
              destructive: true,
              onTap: () => _supprimer(context, ref),
            ),
          ],
        ),
      ],
    );
  }
}

class _FeuilleInfos extends ConsumerStatefulWidget {
  final PassagerModel passager;

  const _FeuilleInfos({required this.passager});

  @override
  ConsumerState<_FeuilleInfos> createState() => _FeuilleInfosState();
}

class _FeuilleInfosState extends ConsumerState<_FeuilleInfos> {
  late final _prenom = TextEditingController(text: widget.passager.prenom);
  late final _nom = TextEditingController(text: widget.passager.nom);
  late final _telephone = TextEditingController(text: widget.passager.telephone ?? '');
  late final _adresse = TextEditingController(text: widget.passager.adresse ?? '');
  late final _email = TextEditingController(text: widget.passager.email);
  bool _chargement = false;
  String? _erreur;

  @override
  void dispose() {
    for (final c in [_prenom, _nom, _telephone, _adresse, _email]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _enregistrer() async {
    final invalide = Valider.requis(_prenom.text, 'votre prénom') ??
        Valider.requis(_nom.text, 'votre nom') ??
        Valider.requis(_telephone.text, 'votre téléphone') ??
        Valider.email(_email.text);
    if (invalide != null) {
      HapticFeedback.heavyImpact();
      setState(() => _erreur = invalide);
      return;
    }
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    try {
      await ref.read(sessionProvider.notifier).modifier(InfosPassager(
            email: _email.text,
            nom: _nom.text,
            prenom: _prenom.text,
            telephone: _telephone.text,
            adresse: _adresse.text,
          ));
      HapticFeedback.mediumImpact();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => _erreur = ApiException.from(e).message);
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Mes informations', style: context.t.titleLarge),
        const SizedBox(height: 18),
        ChampsGroupes(
          onValider: _enregistrer,
          champs: [
            DefChamp(controller: _prenom, icone: Icons.person_outline_rounded, hint: 'Prénom', capitalisation: TextCapitalization.words),
            DefChamp(controller: _nom, icone: Icons.badge_outlined, hint: 'Nom', capitalisation: TextCapitalization.words),
            DefChamp(controller: _telephone, icone: Icons.phone_outlined, hint: 'Téléphone', clavier: TextInputType.phone),
            DefChamp(controller: _adresse, icone: Icons.home_outlined, hint: 'Adresse (facultatif)'),
            DefChamp(controller: _email, icone: Icons.mail_outline_rounded, hint: 'Email', clavier: TextInputType.emailAddress),
          ],
        ),
        if (_erreur != null) ...[const SizedBox(height: 14), MessageErreur(_erreur!)],
        const SizedBox(height: 20),
        MtButton(label: 'Enregistrer', chargement: _chargement, onPressed: _enregistrer),
      ],
    );
  }
}

class _FeuilleMotDePasse extends ConsumerStatefulWidget {
  final PassagerModel passager;

  const _FeuilleMotDePasse({required this.passager});

  @override
  ConsumerState<_FeuilleMotDePasse> createState() => _FeuilleMotDePasseState();
}

class _FeuilleMotDePasseState extends ConsumerState<_FeuilleMotDePasse> {
  final _nouveau = TextEditingController();
  final _confirmation = TextEditingController();
  bool _chargement = false;
  String? _erreur;

  @override
  void dispose() {
    _nouveau.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _enregistrer() async {
    final invalide = Valider.motDePasse(_nouveau.text) ??
        (_nouveau.text != _confirmation.text ? 'Les deux mots de passe ne correspondent pas.' : null);
    if (invalide != null) {
      HapticFeedback.heavyImpact();
      setState(() => _erreur = invalide);
      return;
    }
    final p = widget.passager;
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    try {
      await ref.read(sessionProvider.notifier).modifier(InfosPassager(
            email: p.email,
            nom: p.nom,
            prenom: p.prenom,
            telephone: p.telephone ?? '',
            adresse: p.adresse,
            motDePasse: _nouveau.text,
          ));
      HapticFeedback.mediumImpact();
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Mot de passe modifié.')));
      }
    } catch (e) {
      if (mounted) setState(() => _erreur = ApiException.from(e).message);
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Nouveau mot de passe', style: context.t.titleLarge),
        const SizedBox(height: 18),
        ChampsGroupes(
          onValider: _enregistrer,
          champs: [
            DefChamp(controller: _nouveau, icone: Icons.lock_outline_rounded, hint: 'Nouveau mot de passe', secret: true),
            DefChamp(controller: _confirmation, icone: Icons.lock_reset_rounded, hint: 'Confirmation', secret: true),
          ],
        ),
        if (_erreur != null) ...[const SizedBox(height: 14), MessageErreur(_erreur!)],
        const SizedBox(height: 20),
        MtButton(label: 'Modifier le mot de passe', chargement: _chargement, onPressed: _enregistrer),
      ],
    );
  }
}
