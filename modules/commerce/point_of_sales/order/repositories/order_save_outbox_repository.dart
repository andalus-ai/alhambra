import 'package:kaysir/services/local_database/local_storage_service.dart';

import '../utils/order_save_outbox.dart';
import '../utils/order_save_outbox_codec.dart';

/// Resolves the password used by the shared LocalDB instance.
///
/// Hosts should provide this from their platform secure-storage adapter. The
/// resolver is asynchronous so a keychain/keystore lookup completes before
/// LocalDB is initialized.
abstract interface class POSOrderSaveOutboxEncryptionKeyProvider {
  Future<String> resolvePassword();
}

/// Transitional resolver for installations that still use the historical
/// LocalDB password.
///
/// Keep this only while migrating existing LocalDB databases. It is not a
/// secure key-management implementation: the value is known to the application
/// and must be replaced by a host-provided secure resolver after a verified
/// database re-key migration.
@Deprecated('Override the host key provider with platform secure storage.')
final class LegacyPOSOrderSaveOutboxEncryptionKeyProvider
    implements POSOrderSaveOutboxEncryptionKeyProvider {
  static const legacyPassword = 'kaysir-pos-outbox-local';

  const LegacyPOSOrderSaveOutboxEncryptionKeyProvider();

  @override
  Future<String> resolvePassword() async => legacyPassword;
}

abstract class POSOrderSaveOutboxSnapshotStore {
  Future<Map<String, Object?>?> read();

  Future<void> write(Map<String, Object?> snapshot);
}

class LocalDbPOSOrderSaveOutboxSnapshotStore
    implements POSOrderSaveOutboxSnapshotStore {
  static const defaultStorageKey = 'pos.order_save_outbox.snapshot.v1';

  final String storageKey;
  final POSOrderSaveOutboxEncryptionKeyProvider keyProvider;
  Future<void>? _initialization;

  LocalDbPOSOrderSaveOutboxSnapshotStore({
    this.storageKey = defaultStorageKey,
    required this.keyProvider,
  });

  @override
  Future<Map<String, Object?>?> read() async {
    await _ensureInitialized();
    final stored = await LocalDBService.getPreference(key: storageKey);
    return _asJsonMap(stored);
  }

  @override
  Future<void> write(Map<String, Object?> snapshot) async {
    await _ensureInitialized();
    await LocalDBService.savePreference(key: storageKey, value: snapshot);
  }

  Future<void> _ensureInitialized() {
    return _initialization ??= _initialize();
  }

  Future<void> _initialize() async {
    final password = await keyProvider.resolvePassword();
    if (password.isEmpty) {
      throw StateError(
        'POS outbox encryption key provider returned an empty password.',
      );
    }

    await LocalDBService.initialize(encryptionPassword: password);
  }
}

class MemoryPOSOrderSaveOutboxSnapshotStore
    implements POSOrderSaveOutboxSnapshotStore {
  Map<String, Object?>? _snapshot;

  Map<String, Object?>? get snapshot {
    final value = _snapshot;
    if (value == null) return null;

    return Map<String, Object?>.unmodifiable(value);
  }

  @override
  Future<Map<String, Object?>?> read() async {
    return snapshot;
  }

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

Map<String, Object?>? _asJsonMap(Object? value) {
  if (value == null) return null;
  if (value is Map<String, Object?>) return value;
  if (value is Map) {
    return Map<String, Object?>.from(value);
  }

  throw FormatException(
    'Stored POS order save outbox snapshot must be a map; '
    'found ${value.runtimeType}.',
  );
}
