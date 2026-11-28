import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mali_trans_passager_app/core/error/api_exception.dart';
import 'package:mali_trans_passager_app/core/network/dio_client.dart';
import 'package:mali_trans_passager_app/core/storage/passager_storage.dart';
import 'package:mali_trans_passager_app/features/abonnement/data/abonnement_remote_datasource.dart';
import 'package:mali_trans_passager_app/features/abonnement/data/models/abonnement_models.dart';
import 'package:mali_trans_passager_app/features/auth/presentation/controllers/session_controller.dart';

final abonnementRemoteProvider = Provider<AbonnementRemoteDataSource>((ref) {
  return AbonnementRemoteDataSource(ref.watch(dioProvider));
});

/// Abonnements du passager. Sans réseau : dernière liste connue.
final titresProvider = AsyncNotifierProvider<TitresController, List<TitreModel>>(TitresController.new);

class TitresController extends AsyncNotifier<List<TitreModel>> {
  @override
  Future<List<TitreModel>> build() async {
    final passager = await ref.watch(sessionProvider.future);
    if (passager == null) return const [];
    final storage = ref.read(passagerStorageProvider);
    try {
      final titres = await ref.read(abonnementRemoteProvider).titres(passager.id);
      await storage.ecrireCache('titres', [for (final t in titres) t.toJson()]);
      return titres;
    } on ApiException catch (e) {
      if (!e.injoignable) rethrow;
      final cache = await storage.lireCache('titres');
      if (cache is! List) rethrow;
      return [for (final t in cache.whereType<Map<String, dynamic>>()) TitreModel.fromJson(t)];
    }
  }

  Future<void> rafraichir() async {
    ref.invalidateSelf();
    await future;
  }
}

/// Abonnement à présenter : celui valable maintenant.
final titreCourantProvider = Provider<AsyncValue<TitreModel?>>((ref) {
  return ref.watch(titresProvider).whenData((titres) {
    for (final t in titres) {
      if (t.valideActuellement) return t;
    }
    return null;
  });
});

/// Renouvellement déjà acheté, qui prendra le relais à la fin du titre courant.
final prochainTitreProvider = Provider<TitreModel?>((ref) {
  final titres = ref.watch(titresProvider).value ?? const [];
  for (final t in titres) {
    if (t.aVenir) return t;
  }
  return null;
});

/// QR signé du titre courant. Mis en cache : reste affichable sans réseau
/// jusqu'à son expiration (48 h), et rafraîchi à chaque ouverture.
final qrProvider = AsyncNotifierProvider<QrController, QrAbonnement?>(QrController.new);

class QrController extends AsyncNotifier<QrAbonnement?> {
  @override
  Future<QrAbonnement?> build() async {
    final titre = await ref.watch(titresProvider.future).then((l) {
      for (final t in l) {
        if (t.valideActuellement) return t;
      }
      return null;
    });
    if (titre == null) return null;
    return _charger(titre.codeTitre);
  }

  Future<QrAbonnement?> _charger(String code) async {
    final storage = ref.read(passagerStorageProvider);
    try {
      final qr = await ref.read(abonnementRemoteProvider).qr(code);
      await storage.ecrireCache('qr', qr.toJson());
      return qr;
    } on ApiException catch (e) {
      if (!e.injoignable) rethrow;
      final cache = await storage.lireCache('qr');
      if (cache is Map<String, dynamic> && cache['codeTitre'] == code) return QrAbonnement.fromJson(cache);
      rethrow;
    }
  }

  /// Rafraîchissement silencieux (retour dans l'app, tirer pour actualiser).
  Future<void> rafraichir() async {
    final code = state.value?.codeTitre;
    if (code == null) {
      ref.invalidateSelf();
      return;
    }
    try {
      state = AsyncData(await _charger(code));
    } catch (_) {
      // On garde le QR affiché ; l'écran signale s'il est périmé.
    }
  }
}

/// Offre vendue en agence (affichée quand le passager n'a pas d'abonnement).
final offreProvider = FutureProvider<OffreModel?>((ref) => ref.watch(abonnementRemoteProvider).offreActive());
