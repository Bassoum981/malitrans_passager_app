import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mali_trans_passager_app/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:mali_trans_passager_app/features/auth/data/models/passager_model.dart';
import 'package:mali_trans_passager_app/features/auth/domain/repositories/auth_repository.dart';

/// Passager connecté (`null` = déconnecté). Restauré depuis le stockage au démarrage.
final sessionProvider = AsyncNotifierProvider<SessionController, PassagerModel?>(SessionController.new);

/// Message à afficher sur l'écran de connexion (ex. session expirée).
final messageConnexionProvider = NotifierProvider<MessageConnexion, String?>(MessageConnexion.new);

class MessageConnexion extends Notifier<String?> {
  @override
  String? build() => null;

  void afficher(String? message) => state = message;
}

class SessionController extends AsyncNotifier<PassagerModel?> {
  AuthRepository get _repo => ref.read(authRepositoryProvider);

  @override
  Future<PassagerModel?> build() => _repo.restoreSession();

  Future<void> login(String email, String motDePasse) async {
    final p = await _repo.login(email: email, motDePasse: motDePasse);
    ref.read(messageConnexionProvider.notifier).afficher(null);
    state = AsyncData(p);
  }

  Future<void> inscrire(InfosPassager infos) async {
    final p = await _repo.inscrireEtConnecter(infos);
    ref.read(messageConnexionProvider.notifier).afficher(null);
    state = AsyncData(p);
  }

  Future<void> modifier(InfosPassager infos) async {
    final courant = state.value;
    if (courant == null) return;
    state = AsyncData(await _repo.modifier(courant.id, infos));
  }

  Future<void> rafraichirProfil() async {
    final courant = state.value;
    if (courant == null) return;
    final p = await _repo.rafraichirProfil(courant.id);
    if (p != null) state = AsyncData(p);
  }

  Future<void> supprimerCompte() async {
    final courant = state.value;
    if (courant == null) return;
    await _repo.supprimer(courant.id);
    await logout();
  }

  Future<void> logout() async {
    await _repo.logout();
    state = const AsyncData(null);
  }

  /// Appelé par le client HTTP sur un 403 : token expiré ou compte suspendu.
  Future<void> expirer() async {
    if (state.value == null) return;
    ref.read(messageConnexionProvider.notifier).afficher('Session expirée. Reconnectez-vous.');
    await logout();
  }
}
