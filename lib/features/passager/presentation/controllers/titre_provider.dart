import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mali_trans_passager_app/features/passager/data/models/titre_transport_model.dart';
import 'package:mali_trans_passager_app/features/passager/domain/repositories/titre_repository.dart';

final titreActifProvider = AsyncNotifierProvider.family<
    TitreController,
    TitreTransportModel?,
    int>(
  TitreController.new,
);

class TitreController extends FamilyAsyncNotifier<TitreTransportModel?, int> {
  @override
  FutureOr<TitreTransportModel?> build(int passagerId) async {
    return ref.read(titreRepositoryProvider).getTitreActif(
      passagerId: passagerId,
      forceRefresh: false,
    );
  }

  Future<void> refresh() async {
    final passagerId = arg;
    state = const AsyncLoading();
    state = await AsyncValue.guard(
          () => ref.read(titreRepositoryProvider).getTitreActif(
        passagerId: passagerId,
        forceRefresh: true,
      ),
    );
  }
}