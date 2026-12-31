import 'package:alhambra_commerce_pos_domain/alhambra_commerce_pos_domain.dart';
import 'package:alhambra_commerce_pos_storage/alhambra_commerce_pos_storage.dart';

export 'package:alhambra_commerce_pos_storage/alhambra_commerce_pos_storage.dart';

/// Resolves the password used by a host-owned encrypted persistence adapter.
///
/// The POS module never initializes a database or chooses a storage engine.
/// A host adapter may use this port when its existing database contract
/// requires an encryption password.
abstract interface class POSOrderSaveOutboxEncryptionKeyProvider {
  Future<String> resolvePassword();
}

/// Transitional resolver for installations that still use the historical
/// LocalDB password. This is not a secure key-management implementation.
///
/// Keep this compatibility value only in the host adapter/migration path
/// until existing LocalDB installations have completed a verified re-key.
@Deprecated('Use a host-managed secure key resolver.')
final class LegacyPOSOrderSaveOutboxEncryptionKeyProvider
    implements POSOrderSaveOutboxEncryptionKeyProvider {
  static const legacyPassword = 'kaysir-pos-outbox-local';

  const LegacyPOSOrderSaveOutboxEncryptionKeyProvider();

  @override
  Future<String> resolvePassword() async => legacyPassword;
}

/// In-memory store for tests and explicitly transient sessions only.
///
/// This implementation is not suitable for production offline sales because
/// its contents are lost when the process exits.
class MemoryPOSOrderSaveOutboxSnapshotStore
    implements POSOrderSaveOutboxSnapshotStore {
  Map<String, Object?>? _snapshot;

  Map<String, Object?>? get snapshot {
    final value = _snapshot;
    if (value == null) return null;

    return Map<String, Object?>.unmodifiable(value);
  }

  @override
  Future<Map<String, Object?>?> read() async => snapshot;

  @override
  Future<void> write(Map<String, Object?> snapshot) async {
    _snapshot = Map<String, Object?>.unmodifiable(snapshot);
  }
}

/// Indicates that a persisted POS outbox snapshot exists but cannot be safely
/// decoded. The snapshot is deliberately left untouched so recovery tooling
/// can inspect or quarantine it without losing queued sales.
class POSOrderSaveOutboxCorruptionException implements Exception {
  final Map<String, Object?> snapshot;
  final FormatException cause;

  const POSOrderSaveOutboxCorruptionException({
    required this.snapshot,
    required this.cause,
  });

  @override
  String toString() {
    return 'POS order save outbox snapshot is corrupt or incompatible: '
        '${cause.message}';
  }
}

class POSOrderSaveOutboxRepository {
  final POSOrderSaveOutboxSnapshotStore store;
  final POSOrderSaveOutboxCodec codec;

  const POSOrderSaveOutboxRepository({
    required this.store,
    this.codec = const POSOrderSaveOutboxCodec(),
  });

  /// Inspects storage presence without conflating an unsupported or
  /// inconclusive legacy adapter with an absent snapshot.
  ///
  /// This is a storage-level observation only. It is not sufficient evidence
  /// that a POS store is new: bootstrap must also inspect database identity,
  /// manifests, journal, legacy persistence and restore provenance atomically.
  Future<POSOrderSaveOutboxSnapshotReadResult> inspectSnapshotPresence() async {
    final currentStore = store;
    if (currentStore is! POSOrderSaveOutboxSnapshotPresenceStore) {
      return const POSOrderSaveOutboxSnapshotUnknown();
    }
    return currentStore.inspectSnapshot();
  }

  Future<POSOrderSaveOutbox> load() async {
    final snapshot = await store.read();
    if (snapshot == null) {
      return const POSOrderSaveOutbox.empty();
    }

    try {
      return codec.decode(snapshot);
    } on FormatException catch (error) {
      // Never turn a decode/version error into an empty outbox: doing so can
      // make queued offline sales disappear and later overwrite the snapshot.
      throw POSOrderSaveOutboxCorruptionException(
        snapshot: Map<String, Object?>.unmodifiable(snapshot),
        cause: error,
      );
    }
  }

  Future<void> save(POSOrderSaveOutbox outbox) async {
    await store.write(codec.encode(outbox));
  }

  Future<void> clear() async {
    await save(const POSOrderSaveOutbox.empty());
  }
}
