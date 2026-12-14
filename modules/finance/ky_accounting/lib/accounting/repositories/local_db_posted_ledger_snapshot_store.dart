import 'package:kaysir/services/local_database/local_storage_service.dart';

import 'local_posted_ledger_repository.dart';

/// Legacy preference-backed store.
///
/// This adapter is kept separate from the repository so snapshot parsing and
/// repository behavior can be tested without importing the host LocalDB SDK.
class LocalDbPostedLedgerSnapshotStore implements PostedLedgerSnapshotStore {
  static const defaultStorageKey = 'accounting.posted_ledger.snapshot.v1';

  final String storageKey;
  final String encryptionPassword;
  Future<void>? _initialization;

  LocalDbPostedLedgerSnapshotStore({
    this.storageKey = defaultStorageKey,
    this.encryptionPassword = 'your-secure-password',
  });

  @override
  Future<Map<String, dynamic>?> read() async {
    await _ensureInitialized();
    final stored = await LocalDBService.getPreference(key: storageKey);
    if (stored == null) {
      return null;
    }
    if (stored is Map<String, dynamic>) {
      return stored;
    }
    if (stored is Map) {
      return Map<String, dynamic>.from(stored);
    }
    throw FormatException(
      'Posted-ledger preference $storageKey is not a JSON object.',
    );
  }

  @override
  Future<void> write(Map<String, dynamic> snapshot) async {
    await _ensureInitialized();
    await LocalDBService.savePreference(key: storageKey, value: snapshot);
  }

  Future<void> _ensureInitialized() {
    return _initialization ??= LocalDBService.initialize(
      encryptionPassword: encryptionPassword,
    ).then((_) {});
  }
}
