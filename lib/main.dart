import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mali_trans_passager_app/core/theme/app_theme.dart';
import 'package:mali_trans_passager_app/features/auth/data/models/passager_model.dart';
import 'package:mali_trans_passager_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:mali_trans_passager_app/features/auth/presentation/pages/login_screen.dart';
import 'package:mali_trans_passager_app/features/passager/presentation/controllers/titre_provider.dart';
import 'package:mali_trans_passager_app/features/passager/presentation/pages/carte_titre_screen.dart';

void main() {
  runApp(
    const ProviderScope(
      child: MaliTransPassagerApp(),
    ),
  );
}

class MaliTransPassagerApp extends StatelessWidget {
  const MaliTransPassagerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MaliTrans Passager',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      home: const PassagerGatePage(),
    );
  }
}

class PassagerGatePage extends ConsumerStatefulWidget {
  const PassagerGatePage({super.key});

  @override
  ConsumerState<PassagerGatePage> createState() => _PassagerGatePageState();
}

class _PassagerGatePageState extends ConsumerState<PassagerGatePage> {
  PassagerModel? _passager;
  bool _isCheckingSession = true;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    final restored = await ref.read(authRepositoryProvider).restoreSession();
    if (!mounted) return;
    setState(() {
      _passager = restored;
      _isCheckingSession = false;
    });
  }

  Future<void> _logout() async {
    final currentId = _passager?.id;
    await ref.read(authRepositoryProvider).logout();
    if (currentId != null) {
      ref.invalidate(titreActifProvider(currentId));
    }
    if (!mounted) return;
    setState(() {
      _passager = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isCheckingSession) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_passager == null) {
      return LoginScreen(
        onSuccess: (passager) {
          setState(() {
            _passager = passager;
          });
          ref.invalidate(titreActifProvider(passager.id));
        },
      );
    }

    final passagerId = _passager!.id;
    final titreAsync = ref.watch(titreActifProvider(passagerId));

    return titreAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (err, _) => Scaffold(
        appBar: AppBar(
          title: const Text('MaliTrans Passager'),
          actions: [
            IconButton(
              onPressed: _logout,
              icon: const Icon(Icons.logout),
              tooltip: 'Déconnexion',
            ),
          ],
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  err.toString().replaceFirst('Exception: ', ''),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () =>
                      ref.read(titreActifProvider(passagerId).notifier).refresh(),
                  child: const Text('Réessayer'),
                ),
              ],
            ),
          ),
        ),
      ),
      data: (titre) => CarteTitreScreen(
        passager: _passager!,
        titre: titre,
        onRefresh: () =>
            ref.read(titreActifProvider(passagerId).notifier).refresh(),
        onLogoutTap: _logout,
        onSouscrireTap: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Écran de souscription à brancher sur /api/titres-transport/souscrire.',
              ),
            ),
          );
        },
      ),
    );
  }
}