import 'package:alhambra_data/alhambra_data.dart';

import 'order_save_outbox_repository.dart';

/// Resolves the POS outbox encryption password from the host SecureStore.
///
/// This adapter deliberately does not generate, rotate, migrate or fall back
/// to a legacy key. Existing installations must provision the exact key that
/// protects their database before this resolver is used.
final class SecureStorePOSOrderSaveOutboxEncryptionKeyProvider
    implements POSOrderSaveOutboxEncryptionKeyProvider {
  /// Stable secure-store entry name. This is a lookup identifier, not a secret.
  static const storageKey = 'alhambra.commerce.pos.outbox.encryption_key.v1';

  final SecureStore _secureStore;

  const SecureStorePOSOrderSaveOutboxEncryptionKeyProvider({
    required SecureStore secureStore,
  }) : _secureStore = secureStore;

  @override
  Future<String> resolvePassword() async {
    final password = await _secureStore.read(storageKey);
    if (password == null || password.isEmpty) {
      throw StateError(
        'POS outbox encryption key is not provisioned in secure storage. '
        'Do not generate a replacement key for an existing database.',
      );
    }
    return password;
  }
}
