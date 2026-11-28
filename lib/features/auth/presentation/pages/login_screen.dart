import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mali_trans_passager_app/core/error/api_exception.dart';
import 'package:mali_trans_passager_app/core/theme/app_theme.dart';
import 'package:mali_trans_passager_app/core/ui/components.dart';
import 'package:mali_trans_passager_app/core/ui/formulaire.dart';
import 'package:mali_trans_passager_app/core/ui/motion.dart';
import 'package:mali_trans_passager_app/features/auth/presentation/controllers/session_controller.dart';
import 'package:mali_trans_passager_app/features/auth/presentation/pages/inscription_screen.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _email = TextEditingController();
  final _motDePasse = TextEditingController();
  bool _chargement = false;
  String? _erreur;

  @override
  void initState() {
    super.initState();
    _erreur = ref.read(messageConnexionProvider);
  }

  @override
  void dispose() {
    _email.dispose();
    _motDePasse.dispose();
    super.dispose();
  }

  Future<void> _connecter() async {
    final invalide = Valider.email(_email.text) ?? Valider.requis(_motDePasse.text, 'votre mot de passe');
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
      await ref.read(sessionProvider.notifier).login(_email.text, _motDePasse.text);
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
    final c = context.c;
    final t = context.t;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: LogoMaliTrans()),
                  const SizedBox(height: 24),
                  Text('MaliTrans', textAlign: TextAlign.center, style: t.headlineMedium),
                  const SizedBox(height: 8),
                  Text(
                    'Votre abonnement, les lignes et les horaires\ndu réseau de Bamako.',
                    textAlign: TextAlign.center,
                    style: t.bodyMedium?.copyWith(color: c.labelSecondary),
                  ),
                  const SizedBox(height: 36),
                  ChampsGroupes(
                    onValider: _connecter,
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
                        hint: 'Mot de passe',
                        secret: true,
                        autofill: const [AutofillHints.password],
                      ),
                    ],
                  ),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    child: _erreur == null
                        ? const SizedBox(width: double.infinity)
                        : Padding(padding: const EdgeInsets.only(top: 16), child: MessageErreur(_erreur!)),
                  ),
                  const SizedBox(height: 24),
                  MtButton(label: 'Se connecter', chargement: _chargement, onPressed: _connecter),
                  const SizedBox(height: 28),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('Pas encore de compte ?', style: t.bodyMedium?.copyWith(color: c.labelSecondary)),
                      Pressable(
                        scale: 0.95,
                        onTap: () => Navigator.of(context).push(
                          RouteDepuisLeBas(builder: (_) => const InscriptionScreen()),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: Text(
                            'Créer un compte',
                            style: t.bodyMedium?.copyWith(color: c.tint, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pastille de marque.
class LogoMaliTrans extends StatelessWidget {
  final double taille;

  const LogoMaliTrans({super.key, this.taille = 72});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      width: taille,
      height: taille,
      decoration: BoxDecoration(color: c.primaryFill, borderRadius: BorderRadius.circular(taille * 0.28)),
      child: Icon(Icons.directions_bus_rounded, size: taille * 0.55, color: c.onPrimaryFill),
    );
  }
}
