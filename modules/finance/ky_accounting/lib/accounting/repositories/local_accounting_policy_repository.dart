import 'dart:async';
import '../../accounting_core/ports/finance_snapshot_storage.dart';


import '../models/accounting_policy_profile.dart';
import 'accounting_policy_repository.dart';

typedef AccountingPolicySnapshotStore = FinanceSnapshotStore;

class LocalAccountingPolicyRepository extends InMemoryAccountingPolicyRepository
    implements HydratableAccountingPolicyRepository {
  final AccountingPolicySnapshotStore store;
  Future<void>? _hydrateFuture;
  Future<void>? _persistFuture;
  bool _dirtyDuringHydrate = false;

  LocalAccountingPolicyRepository({required this.store, super.profile});

  @override
  Future<void> hydrate() {
    return _hydrateFuture ??= _hydrateFromStore();
  }

  @override
  Future<void> persist() {
    return _queuePersist();
  }

  @override
  void saveProfile(AccountingPolicyProfile profile) {
    super.saveProfile(profile);
    _dirtyDuringHydrate = true;
    unawaited(_queuePersist());
  }

  Future<void> _hydrateFromStore() async {
    final Map<String, dynamic>? data;
    try {
      data = await store.read();
    } catch (_) {
      rethrow;
    }

    if (data == null || _dirtyDuringHydrate) {
      if (_dirtyDuringHydrate) {
        await _queuePersist();
      }
      return;
    }

    final rawProfile = data['profile'];
    final profileJson = _asJsonMap(rawProfile);
    if (profileJson == null) {
      return;
    }

    try {
      super.saveProfile(AccountingPolicyProfile.fromJson(profileJson));
    } catch (_) {
      rethrow;
    }
  }

  Future<void> _queuePersist() {
    final pending = _persistFuture?.catchError((_) {}) ?? Future<void>.value();
    return _persistFuture = pending.then((_) {
      return store.write({
        'schemaVersion': 1,
        'profile': loadProfile().toJson(),
      });
    });
  }
}

Map<String, dynamic>? _asJsonMap(Object? value) {
  if (value is Map<String, dynamic>) {
    return value;
  }
  if (value is Map) {
    return Map<String, dynamic>.from(value);
  }
  return null;
}
