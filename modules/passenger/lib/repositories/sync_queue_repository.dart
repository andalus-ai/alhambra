import '../core/storage/local_store.dart';
import '../models/sync_models.dart';

const _queueKey = 'pending_sync_actions';

/// Persists the queue of actions waiting for connectivity to return
/// (2.22 Offline & Connectivity). A real implementation might use a proper
/// local database (Drift/Isar) for a large queue; `shared_preferences` via
/// [LocalStore] is plenty for a handful of pending mutations.
abstract class SyncQueueRepository {
  Future<List<PendingAction>> fetchQueue();
  Future<void> enqueue(PendingAction action);
  Future<void> remove(String id);
  Future<void> clear();
}

class PersistedSyncQueueRepository implements SyncQueueRepository {
  @override
  Future<List<PendingAction>> fetchQueue() async {
    final saved = await LocalStore.getJson(_queueKey);
    if (saved == null) return [];
    try {
      return (saved['actions'] as List).map((a) => PendingAction.fromJson(a as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _save(List<PendingAction> actions) {
    return LocalStore.setJson(_queueKey, {'actions': actions.map((a) => a.toJson()).toList()});
  }

  @override
  Future<void> enqueue(PendingAction action) async {
    final current = await fetchQueue();
    await _save([...current, action]);
  }

  @override
  Future<void> remove(String id) async {
    final current = await fetchQueue();
    await _save(current.where((a) => a.id != id).toList());
  }

  @override
  Future<void> clear() => LocalStore.remove(_queueKey);
}
