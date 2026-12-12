import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../modules/commerce/point_of_sales/order/repositories/order_save_outbox_repository_provider.dart';
import '../../../modules/commerce/point_of_sales/order/utils/order_save_outbox.dart';

void main() {
  group('POS outbox host persistence composition', () {
    test('fails closed when a host has not configured durable storage', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(
        () => container.read(posOrderSaveOutboxRepositoryProvider),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            contains('No POS outbox persistence adapter is configured'),
          ),
        ),
      );
    });

    test('requires explicit host-managed encryption key composition', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(
        () => container.read(posOrderSaveOutboxEncryptionKeyProvider),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            contains('No POS outbox encryption-key resolver is configured'),
          ),
        ),
      );
    });

    test(
      'uses the host-injected snapshot store for repository operations',
      () async {
        final store = MemoryPOSOrderSaveOutboxSnapshotStore();
        final container = ProviderContainer(
          overrides: [
            posOrderSaveOutboxSnapshotStoreProvider.overrideWithValue(store),
          ],
        );
        addTearDown(container.dispose);

        final repository = container.read(posOrderSaveOutboxRepositoryProvider);
        await repository.save(const POSOrderSaveOutbox.empty());

        expect(await repository.load(), isA<POSOrderSaveOutbox>());
        expect(store.snapshot?['schemaVersion'], isNotNull);
      },
    );
  });
}
