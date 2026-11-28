import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mali_trans_passager_app/core/theme/app_theme.dart';
import 'package:mali_trans_passager_app/core/ui/components.dart';
import 'package:mali_trans_passager_app/core/ui/motion.dart';
import 'package:mali_trans_passager_app/core/ui/page.dart';
import 'package:mali_trans_passager_app/features/abonnement/presentation/controllers/abonnement_controller.dart';
import 'package:mali_trans_passager_app/features/abonnement/presentation/pages/pass_screen.dart';
import 'package:mali_trans_passager_app/features/activite/activite_screen.dart';
import 'package:mali_trans_passager_app/features/auth/presentation/controllers/session_controller.dart';
import 'package:mali_trans_passager_app/features/auth/presentation/pages/login_screen.dart';
import 'package:mali_trans_passager_app/features/compte/compte_screen.dart';
import 'package:mali_trans_passager_app/features/reseau/presentation/pages/lignes_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('fr_FR');
  runApp(
    ProviderScope(
      // Pas de nouvelle tentative automatique : les erreurs s'affichent avec « Réessayer ».
      retry: (_, _) => null,
      child: const MaliTransPassagerApp(),
    ),
  );
}

class MaliTransPassagerApp extends StatelessWidget {
  const MaliTransPassagerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MaliTrans',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      themeAnimationDuration: const Duration(milliseconds: 300),
      home: const PassagerGatePage(),
    );
  }
}

class PassagerGatePage extends ConsumerWidget {
  const PassagerGatePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final Widget ecran = session.when(
      loading: () => const Scaffold(key: ValueKey('chargement'), body: Center(child: CircularProgressIndicator())),
      error: (_, _) => const LoginScreen(key: ValueKey('login')),
      data: (p) => p == null ? const LoginScreen(key: ValueKey('login')) : const _Onglets(key: ValueKey('app')),
    );
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 260),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: ecran,
    );
  }
}

class _Onglets extends ConsumerStatefulWidget {
  const _Onglets({super.key});

  @override
  ConsumerState<_Onglets> createState() => _OngletsState();
}

class _OngletsState extends ConsumerState<_Onglets> {
  int _index = 0;
  late final AppLifecycleListener _cycle;

  @override
  void initState() {
    super.initState();
    // Retour dans l'app : QR rafraîchi (il change toutes les 48 h).
    _cycle = AppLifecycleListener(onResume: () => ref.read(qrProvider.notifier).rafraichir());
  }

  @override
  void dispose() {
    _cycle.dispose();
    super.dispose();
  }

  void _aller(int i) {
    if (i == _index) return;
    HapticFeedback.selectionClick();
    setState(() => _index = i);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          IndexedStack(
            index: _index,
            children: const [PassScreen(), LignesScreen(), ActiviteScreen(), CompteScreen()],
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _BarreOnglets(
              index: _index,
              onChange: _aller,
              items: const [
                (Icons.qr_code_2_rounded, 'Mon pass'),
                (Icons.route_rounded, 'Lignes'),
                (Icons.receipt_long_rounded, 'Activité'),
                (Icons.person_rounded, 'Compte'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Barre d'onglets translucide : le contenu défile dessous.
class _BarreOnglets extends StatelessWidget {
  final int index;
  final ValueChanged<int> onChange;
  final List<(IconData, String)> items;

  const _BarreOnglets({required this.index, required this.onChange, required this.items});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final bas = MediaQuery.paddingOf(context).bottom;
    return Glass(
      child: Container(
        decoration: BoxDecoration(border: Border(top: BorderSide(color: c.separator, width: 0.5))),
        padding: EdgeInsets.only(top: 6, bottom: bas > 0 ? bas : 8),
        height: hauteurBarreOnglets - 20 + (bas > 0 ? bas : 8),
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++)
              Expanded(
                child: Pressable(
                  onTap: () => onChange(i),
                  scale: 0.9,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(items[i].$1, color: i == index ? c.tint : c.labelSecondary, size: 26),
                      const SizedBox(height: 3),
                      Text(
                        items[i].$2,
                        style: context.t.labelSmall?.copyWith(
                          color: i == index ? c.tint : c.labelSecondary,
                          fontSize: 11,
                          letterSpacing: 0.1,
                          fontWeight: i == index ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
