import 'package:alhambra_data/alhambra_data.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../modules/commerce/point_of_sales/order/repositories/secure_store_pos_outbox_key_provider.dart';

void main() {
  group('SecureStorePOSOrderSaveOutboxEncryptionKeyProvider', () {
    test('resolves the provisioned key without modifying it', () async {
      final secureStore = InMemorySecureStore();
      await secureStore.write(
        SecureStorePOSOrderSaveOutboxEncryptionKeyProvider.storageKey,
        'existing-database-key',
      );
      final provider = SecureStorePOSOrderSaveOutboxEncryptionKeyProvider(
        secureStore: secureStore,
      );

      expect(await provider.resolvePassword(), 'existing-database-key');
      expect(
        await secureStore.read(
          SecureStorePOSOrderSaveOutboxEncryptionKeyProvider.storageKey,
        ),
        'existing-database-key',
      );
    });

    test('fails closed when the key is missing', () async {
      final provider = SecureStorePOSOrderSaveOutboxEncryptionKeyProvider(
        secureStore: InMemorySecureStore(),
      );

      await expectLater(
        provider.resolvePassword(),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            contains('Do not generate a replacement key'),
          ),
        ),
      );
    });

    test('fails closed for an empty key', () async {
      final secureStore = InMemorySecureStore();
      await secureStore.write(
        SecureStorePOSOrderSaveOutboxEncryptionKeyProvider.storageKey,
        '',
      );
      final provider = SecureStorePOSOrderSaveOutboxEncryptionKeyProvider(
        secureStore: secureStore,
      );

      await expectLater(provider.resolvePassword(), throwsStateError);
    });
  });
}
