import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:alhambra_commerce_pos_domain/alhambra_commerce_pos_domain.dart';

import '../../../modules/commerce/point_of_sales/order/repositories/order_save_outbox_repository.dart';
import '../../../modules/commerce/point_of_sales/order/states/order_save_outbox_provider.dart';

void main() {
  group('POS outbox persistence lifecycle', () {
    test('surfaces a failed write and allows a later write to recover', () async {
      final store = _TestSnapshotStore()..failNextWrite = true;
      final notifier = POSOrderSaveOutboxNotifier(
        repository: POSOrderSaveOutboxRepository(store: store),
      );
      addTearDown(notifier.dispose);

      notifier.enqueue(_envelope(), queuedAt: DateTime.utc(2026, 12, 15));
      await expectLater(
        notifier.flushPersistence(),
        throwsA(isA<StateError>()),
      );
      expect(notifier.persistenceError, isA<StateError>());

      notifier.markSending(
        'pos-order:order-1:open:2026-12-15T00:00:00.000Z',
        attemptedAt: DateTime.utc(2026, 12, 15, 0, 1),
      );
      await notifier.flushPersistence();

      expect(notifier.persistenceError, isNull);
      expect(store.writes, hasLength(2));
      final saved = const POSOrderSaveOutboxCodec().decode(store.snapshot!);
      expect(saved.sendingCount, 1);
      expect(saved.entries.single.attempts, 1);
    });

    test('serializes writes and persists the newest snapshot last', () async {
      final store = _TestSnapshotStore()..blockFirstWrite = true;
      final notifier = POSOrderSaveOutboxNotifier(
        repository: POSOrderSaveOutboxRepository(store: store),
      );
      addTearDown(notifier.dispose);

      notifier.enqueue(_envelope(), queuedAt: DateTime.utc(2026, 12, 15));
      notifier.markSending(
        'pos-order:order-1:open:2026-12-15T00:00:00.000Z',
        attemptedAt: DateTime.utc(2026, 12, 15, 0, 1),
      );

      expect(store.writeStarted, 1);
      store.releaseFirstWrite.complete();
      await notifier.flushPersistence();

      expect(store.writeStarted, 2);
      final saved = const POSOrderSaveOutboxCodec().decode(store.snapshot!);
      expect(saved.sendingCount, 1);
    });

    test('local mutations made during hydration are not overwritten', () async {
      final store = _TestSnapshotStore()..blockRead = true;
      final notifier = POSOrderSaveOutboxNotifier(
        repository: POSOrderSaveOutboxRepository(store: store),
      );
      addTearDown(notifier.dispose);

      final hydration = notifier.hydrate();
      notifier.enqueue(_envelope(), queuedAt: DateTime.utc(2026, 12, 15));
      store.releaseRead.complete(const POSOrderSaveOutbox.empty());
      await hydration;
      await notifier.flushPersistence();

      expect(notifier.snapshot.entries, hasLength(1));
      final saved = const POSOrderSaveOutboxCodec().decode(store.snapshot!);
      expect(saved.entries, hasLength(1));
    });
  });
}

POSOrderPayloadEnvelope _envelope() {
  return POSOrderPayloadEnvelope(
    schemaVersion: posOrderPayloadSchemaVersion,
    idempotencyKey: 'pos-order:order-1:open:2026-12-15T00:00:00.000Z',
    source: 'pos',
    preparedAt: DateTime.utc(2026, 12, 15),
    payload: const {'id': 'order-1'},
  );
}

class _TestSnapshotStore implements POSOrderSaveOutboxSnapshotStore {
  bool failNextWrite = false;
  bool blockFirstWrite = false;
  bool blockRead = false;
  int writeStarted = 0;
  final writes = <Map<String, Object?>>[];
  Map<String, Object?>? snapshot;
  final releaseFirstWrite = Completer<void>();
  final releaseRead = Completer<Map<String, Object?>?>();

  @override
  Future<Map<String, Object?>?> read() async {
    if (blockRead) return releaseRead.future;
    return snapshot;
  }

  @override
  Future<void> write(Map<String, Object?> value) async {
    writeStarted++;
    if (failNextWrite) {
      failNextWrite = false;
      throw StateError('injected write failure');
    }
    if (blockFirstWrite && writeStarted == 1) {
      await releaseFirstWrite.future;
    }
    snapshot = Map<String, Object?>.unmodifiable(value);
    writes.add(snapshot!);
  }
}
