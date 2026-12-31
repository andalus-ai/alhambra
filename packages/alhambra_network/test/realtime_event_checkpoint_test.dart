import 'package:alhambra_network/alhambra_network.dart';
import 'package:test/test.dart';

final class _MemoryCheckpointStore
    implements RealtimeSubscriptionCheckpointStore {
  final Map<String, RealtimeSubscriptionCheckpoint> values = {};

  @override
  Future<RealtimeSubscriptionCheckpoint?> load(String subscriptionId) async =>
      values[subscriptionId];

  @override
  Future<void> save(RealtimeSubscriptionCheckpoint checkpoint) async {
    values[checkpoint.subscriptionId] = checkpoint;
  }
}

RealtimeMessage _event(int sequence, {String? cursor}) => RealtimeMessage(
      messageId: 'event-$sequence',
      kind: RealtimeSubscriptionMessageKind.event,
      sentAt: DateTime.utc(2026),
      sequence: sequence,
      payload: {
        'subscription_id': 'orders',
        if (cursor != null) 'cursor': cursor,
        'order_id': 'order-$sequence',
      },
    );

void main() {
  group('RealtimeEventCheckpointTracker', () {
    test('does not persist a received event until consumer commits', () async {
      final store = _MemoryCheckpointStore();
      final tracker = RealtimeEventCheckpointTracker(store: store);

      final decision = await tracker.classify(
        subscriptionId: 'orders',
        message: _event(10, cursor: 'cursor-10'),
      );

      expect(decision.disposition, RealtimeEventDisposition.inOrder);
      expect(store.values, isEmpty);
      await decision.commit();
      expect(store.values['orders']?.sequence, 10);
      expect(store.values['orders']?.cursor, 'cursor-10');
      tracker.dispose();
    });

    test('suppresses duplicate and stale sequence values', () async {
      final store = _MemoryCheckpointStore();
      final tracker = RealtimeEventCheckpointTracker(store: store);
      final first = await tracker.classify(
        subscriptionId: 'orders',
        message: _event(4),
      );
      await first.commit();

      final duplicate = await tracker.classify(
        subscriptionId: 'orders',
        message: _event(4),
      );
      expect(duplicate.disposition, RealtimeEventDisposition.duplicate);
      await duplicate.commit();
      expect(store.values['orders']?.sequence, 4);
      tracker.dispose();
    });

    test('detects a gap and requires explicit recovery before commit', () async {
      final store = _MemoryCheckpointStore();
      final tracker = RealtimeEventCheckpointTracker(store: store);
      final first = await tracker.classify(
        subscriptionId: 'orders',
        message: _event(20),
      );
      await first.commit();

      final gap = await tracker.classify(
        subscriptionId: 'orders',
        message: _event(23),
      );
      expect(gap.disposition, RealtimeEventDisposition.gap);
      expect(gap.expectedSequence, 21);
      await expectLater(gap.commit(), throwsA(isA<StateError>()));
      expect(store.values['orders']?.sequence, 20);

      await gap.commitAfterGapRecovery();
      expect(store.values['orders']?.sequence, 23);
      tracker.dispose();
    });

    test('reloads committed position from the store', () async {
      final store = _MemoryCheckpointStore();
      final firstTracker = RealtimeEventCheckpointTracker(store: store);
      final first = await firstTracker.classify(
        subscriptionId: 'orders',
        message: _event(7, cursor: 'opaque-7'),
      );
      await first.commit();
      firstTracker.dispose();

      final restarted = RealtimeEventCheckpointTracker(store: store);
      final duplicate = await restarted.classify(
        subscriptionId: 'orders',
        message: _event(7),
      );
      expect(duplicate.disposition, RealtimeEventDisposition.duplicate);
      expect((await restarted.checkpointFor('orders'))?.cursor, 'opaque-7');
      restarted.dispose();
    });

    test('rejects missing, negative and non-integer sequence metadata', () async {
      final tracker = RealtimeEventCheckpointTracker(
        store: _MemoryCheckpointStore(),
      );
      for (final sequence in <Object?>[null, -1, 0, '12']) {
        final message = RealtimeMessage(
          messageId: 'invalid-$sequence',
          kind: RealtimeSubscriptionMessageKind.event,
          sentAt: DateTime.utc(2026),
          sequence: sequence,
          payload: const {'subscription_id': 'orders'},
        );
        await expectLater(
          tracker.classify(subscriptionId: 'orders', message: message),
          throwsA(isA<FormatException>()),
        );
      }
      tracker.dispose();
    });


    test('rejects an event scoped to a different subscription', () async {
      final tracker = RealtimeEventCheckpointTracker(
        store: _MemoryCheckpointStore(),
      );
      await expectLater(
        tracker.classify(
          subscriptionId: 'orders',
          message: RealtimeMessage(
            messageId: 'wrong-subscription',
            kind: RealtimeSubscriptionMessageKind.event,
            sentAt: DateTime.utc(2026),
            sequence: 1,
            payload: const {'subscription_id': 'inventory'},
          ),
        ),
        throwsA(isA<FormatException>()),
      );
      tracker.dispose();
    });

    test('keeps checkpoint positions isolated by subscription', () async {
      final store = _MemoryCheckpointStore();
      final tracker = RealtimeEventCheckpointTracker(store: store);
      final orders = await tracker.classify(
        subscriptionId: 'orders',
        message: _event(5),
      );
      await orders.commit();

      final inventory = await tracker.classify(
        subscriptionId: 'inventory',
        message: RealtimeMessage(
          messageId: 'inventory-2',
          kind: RealtimeSubscriptionMessageKind.event,
          sentAt: DateTime.utc(2026),
          sequence: 2,
          payload: const {'subscription_id': 'inventory'},
        ),
      );
      expect(inventory.disposition, RealtimeEventDisposition.inOrder);
      expect((await tracker.checkpointFor('orders'))?.sequence, 5);
      expect(await tracker.checkpointFor('inventory'), isNull);
      tracker.dispose();
    });
  });
}
