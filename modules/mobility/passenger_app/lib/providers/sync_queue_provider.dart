import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/sync_models.dart';
import '../repositories/sync_queue_repository.dart';
import 'settings_provider.dart';
import 'wallet_provider.dart';

final syncQueueRepositoryProvider = Provider<SyncQueueRepository>((ref) => PersistedSyncQueueRepository());

/// The real, persisted list of actions waiting for connectivity — replaces
/// the old fake `StateProvider<int>` that just counted up and reset itself.
class SyncQueueNotifier extends StateNotifier<List<PendingAction>> {
  final SyncQueueRepository _repository;

  SyncQueueNotifier(this._repository) : super([]) {
    _restore();
  }

  Future<void> _restore() async {
    final queue = await _repository.fetchQueue();
    if (mounted) state = queue;
  }

  Future<void> enqueueWalletTopUp(double amount) async {
    final action = PendingAction(
      id: 'sync_${DateTime.now().millisecondsSinceEpoch}',
      type: SyncActionType.walletTopUp,
      payload: {'amount': amount},
      createdAt: DateTime.now(),
    );
    await _repository.enqueue(action);
    state = [...state, action];
  }

  Future<void> remove(String id) async {
    await _repository.remove(id);
    state = state.where((a) => a.id != id).toList();
  }
}

final syncQueueProvider = StateNotifierProvider<SyncQueueNotifier, List<PendingAction>>((ref) {
  return SyncQueueNotifier(ref.watch(syncQueueRepositoryProvider));
});

/// Number of actions still waiting to sync — a real derived value now,
/// consumed by [ConnectivityBanner] and anywhere else that showed the old
/// fake count.
final pendingSyncCountProvider = Provider<int>((ref) => ref.watch(syncQueueProvider).length);

/// Watch this once near the app root (see `main.dart`) to keep the
/// coordinator alive for the whole session: whenever connectivity flips
/// from offline to online, it replays every queued action against the real
/// notifiers (currently just wallet top-ups) and removes them from the
/// queue as each one completes.
final syncCoordinatorProvider = Provider<void>((ref) {
  ref.listen<bool>(isOnlineProvider, (previous, isOnline) {
    if (previous == false && isOnline == true) {
      _drainQueue(ref);
    }
  });
});

Future<void> _drainQueue(Ref ref) async {
  final queue = ref.read(syncQueueProvider);
  for (final action in queue) {
    switch (action.type) {
      case SyncActionType.walletTopUp:
        final amount = (action.payload['amount'] as num).toDouble();
        await ref.read(walletProvider.notifier).topUp(amount);
        break;
    }
    await ref.read(syncQueueProvider.notifier).remove(action.id);
  }
}
