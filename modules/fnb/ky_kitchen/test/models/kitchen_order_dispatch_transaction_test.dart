import 'package:flutter_test/flutter_test.dart';
import 'package:ky_kitchen/ky_kitchen.dart';

void main() {
  test('outbox event preserves immutable dispatch references', () {
    final ids = ['ticket-1'];
    final event = KitchenOrderDispatchOutboxEvent(
      eventId: 'event-1',
      scopeId: 'tenant-a',
      idempotencyKey: 'order-1:1',
      orderId: 'order-1',
      orderRevision: 1,
      ticketIds: ids,
      occurredAt: DateTime.utc(2026, 12, 13),
    );
    ids.add('ticket-2');

    expect(event.ticketIds, ['ticket-1']);
    expect(
      () => event.ticketIds.add('ticket-3'),
      throwsUnsupportedError,
    );
  });

  test('dispatcher acknowledges successful publication with lease token', () async {
    final store = _Store();
    final publisher = _Publisher();
    final dispatcher = KitchenOrderDispatchOutboxDispatcher(
      store: store,
      publisher: publisher,
      workerId: 'worker-1',
      clock: () => DateTime.utc(2026, 12, 13),
    );

    final report = await dispatcher.dispatchBatch();

    expect(report.claimed, 1);
    expect(report.delivered, 1);
    expect(store.acknowledgedToken, 'lease-1');
    expect(publisher.published, ['event-1']);
  });

  test('dispatcher reschedules failed publication with bounded backoff', () async {
    final store = _Store();
    final publisher = _Publisher()..failure = StateError('transport down');
    final dispatcher = KitchenOrderDispatchOutboxDispatcher(
      store: store,
      publisher: publisher,
      workerId: 'worker-1',
      maxAttempts: 3,
      backoff: (attempt) => Duration(seconds: attempt * 10),
      clock: () => DateTime.utc(2026, 12, 13),
    );

    final report = await dispatcher.dispatchBatch();

    expect(report.rescheduled, 1);
    expect(store.savedErrorCode, 'StateError');
    expect(store.savedNextAttemptAt, DateTime.utc(2026, 12, 13, 0, 0, 10));
    expect(store.acknowledgedToken, isNull);
  });

  test('final failed attempt is reported as dead-lettered', () async {
    final store = _Store(attempt: 3);
    final publisher = _Publisher()..failure = StateError('transport down');
    final dispatcher = KitchenOrderDispatchOutboxDispatcher(
      store: store,
      publisher: publisher,
      workerId: 'worker-1',
      maxAttempts: 3,
      clock: () => DateTime.utc(2026, 12, 13),
    );

    final report = await dispatcher.dispatchBatch();

    expect(report.deadLettered, 1);
    expect(report.rescheduled, 0);
  });

  test('stale lease acknowledgement is not counted as delivered', () async {
    final store = _Store()..acceptAcknowledgement = false;
    final dispatcher = KitchenOrderDispatchOutboxDispatcher(
      store: store,
      publisher: _Publisher(),
      workerId: 'worker-1',
      clock: () => DateTime.utc(2026, 12, 13),
    );

    final report = await dispatcher.dispatchBatch();

    expect(report.claimed, 1);
    expect(report.delivered, 0);
  });
}

class _Store implements KitchenOrderDispatchOutboxPort {
  _Store({this.attempt = 1});

  final int attempt;
  bool acceptAcknowledgement = true;
  String? acknowledgedToken;
  String? savedErrorCode;
  DateTime? savedNextAttemptAt;

  final event = KitchenOrderDispatchOutboxEvent(
    eventId: 'event-1',
    scopeId: 'tenant-a',
    idempotencyKey: 'order-1:1',
    orderId: 'order-1',
    orderRevision: 1,
    ticketIds: const ['ticket-1'],
    occurredAt: DateTime.utc(2026, 12, 13),
  );

  @override
  Future<List<KitchenDispatchOutboxLease>> claim({
    required String workerId,
    required DateTime now,
    required Duration leaseDuration,
    required int limit,
    required int maxAttempts,
  }) async => [
    KitchenDispatchOutboxLease(
      event: event,
      attempt: attempt,
      leaseToken: 'lease-1',
      leaseUntil: now.add(leaseDuration),
    ),
  ];

  @override
  Future<bool> markDelivered({
    required String eventId,
    required String leaseToken,
    required DateTime deliveredAt,
  }) async {
    acknowledgedToken = leaseToken;
    return acceptAcknowledgement;
  }

  @override
  Future<bool> reschedule({
    required String eventId,
    required String leaseToken,
    required DateTime nextAttemptAt,
    required String errorCode,
    required int maxAttempts,
  }) async {
    savedErrorCode = errorCode;
    savedNextAttemptAt = nextAttemptAt;
    return true;
  }
}

class _Publisher implements KitchenOrderDispatchPublisher {
  Object? failure;
  final published = <String>[];

  @override
  Future<void> publish(KitchenOrderDispatchOutboxEvent event) async {
    final error = failure;
    if (error != null) throw error;
    published.add(event.eventId);
  }
}
