import 'dart:convert';
import 'dart:io';

import 'package:alhambra_commerce_pos_domain/alhambra_commerce_pos_domain.dart';
import 'package:test/test.dart';

void main() {
  final fixtureFile = File('test/fixtures/pos_order_save_outbox_v1.json');

  Map<String, Object?> readFixture() {
    return Map<String, Object?>.from(
      jsonDecode(fixtureFile.readAsStringSync()) as Map<String, dynamic>,
    );
  }

  group('POSOrderSaveOutboxCodec v1 compatibility', () {
    test('decodes the v1 fixture and recovers interrupted sends', () {
      final restored = const POSOrderSaveOutboxCodec().decode(readFixture());

      expect(posOrderSaveOutboxSchemaVersion, 'kaysir.pos.order_outbox.v1');
      expect(restored.entries, hasLength(2));
      expect(restored.entries.map((entry) => entry.status), [
        POSOrderSaveOutboxStatus.pending,
        POSOrderSaveOutboxStatus.pending,
      ]);
      expect(restored.entries.map((entry) => entry.attempts), [2, 1]);
      expect(restored.activity, hasLength(4));
      expect(
        restored.activity.last.type,
        POSOrderSaveOutboxActivityType.clearedSent,
      );
    });

    test('round-trips the exact persisted shape when recovery is disabled', () {
      const codec = POSOrderSaveOutboxCodec();
      final fixture = readFixture();
      final restored = codec.decode(fixture, resetInFlight: false);

      expect(
        codec.encode(
          restored,
          encodedAt: DateTime.parse('2026-12-12T10:00:00.000Z'),
        ),
        fixture,
      );
    });

    test('sanitizes previously persisted failure messages during decoding', () {
      final snapshot = readFixture();
      final firstEntry = (snapshot['entries']! as List<Object?>).first
          as Map<String, Object?>;
      firstEntry['lastError'] = 'database password leaked';
      snapshot['activityCount'] = 5;
      (snapshot['activity']! as List<Object?>).add({
        'type': 'failed',
        'occurredAt': '2026-12-12T09:55:00.000Z',
        'idempotencyKey': firstEntry['idempotencyKey'],
        'orderId': 'order-100',
        'message': 'private request payload leaked',
        'count': null,
      });

      final restored = const POSOrderSaveOutboxCodec().decode(snapshot);

      expect(restored.entries.first.lastError, posOrderSaveFailureFallback);
      expect(restored.activity.last.message, posOrderSaveFailureFallback);
    });

    test('rejects corrupt counts, unknown statuses and non-string map keys', () {
      final badCount = readFixture()..['entryCount'] = 7;
      expect(
        () => const POSOrderSaveOutboxCodec().decode(badCount),
        throwsFormatException,
      );

      final badStatus = readFixture();
      final statusEntry = (badStatus['entries']! as List<Object?>).first
          as Map<String, Object?>;
      statusEntry['status'] = 'unknown';
      expect(
        () => const POSOrderSaveOutboxCodec().decode(badStatus),
        throwsFormatException,
      );

      final badPayload = readFixture();
      final payloadEntry = (badPayload['entries']! as List<Object?>).first
          as Map<String, Object?>;
      final envelope = payloadEntry['envelope']! as Map<String, Object?>;
      envelope['payload'] = <int, Object?>{1: 'invalid'};
      expect(
        () => const POSOrderSaveOutboxCodec().decode(badPayload),
        throwsFormatException,
      );
    });
  });

  group('POSOrderSaveOutbox state transitions', () {
    late POSOrderSaveOutbox outbox;
    late POSOrderPayloadEnvelope envelope;

    setUp(() {
      envelope = POSOrderPayloadEnvelope(
        schemaVersion: posOrderPayloadSchemaVersion,
        idempotencyKey: 'pos-order:state-test',
        source: 'alhambra.test',
        preparedAt: DateTime.utc(2026, 12, 13),
        payload: const {'id': 'state-test', 'total': 100},
      );
      outbox = const POSOrderSaveOutbox.empty().enqueue(
        envelope,
        queuedAt: DateTime.utc(2026, 12, 13),
      );
    });

    test('enqueue is idempotent and appends activity only once', () {
      final duplicate = outbox.enqueue(envelope);

      expect(identical(duplicate, outbox), isTrue);
      expect(outbox.entries, hasLength(1));
      expect(outbox.activity.single.type, POSOrderSaveOutboxActivityType.queued);
    });

    test('tracks sending, sent and removal transitions', () {
      final sending = outbox.markSending(envelope.idempotencyKey);
      expect(sending.sendingCount, 1);
      expect(sending.entries.single.attempts, 1);

      final sent = sending.markSent(envelope.idempotencyKey);
      expect(sent.sentCount, 1);
      expect(sent.entries.single.isTerminal, isTrue);

      final removed = sent.remove(envelope.idempotencyKey);
      expect(removed.isEmpty, isTrue);
      expect(removed.activity.last.type, POSOrderSaveOutboxActivityType.removed);
    });

    test('clears sent entries and records the cleared count', () {
      final sent = outbox.markSending(envelope.idempotencyKey).markSent(
        envelope.idempotencyKey,
      );
      final cleared = sent.clearSent();

      expect(cleared.isEmpty, isTrue);
      expect(cleared.activity.last.type, POSOrderSaveOutboxActivityType.clearedSent);
      expect(cleared.activity.last.count, 1);
    });

    test('sanitizes failures by default and supports explicit retry', () {
      final failed = outbox.markFailed(
        envelope.idempotencyKey,
        StateError('secret token must not be persisted'),
      );
      expect(failed.failedCount, 1);
      expect(failed.entries.single.lastError, posOrderSaveFailureFallback);
      expect(failed.activity.last.message, posOrderSaveFailureFallback);

      final retried = failed.retryFailed(envelope.idempotencyKey);
      expect(retried.pendingCount, 1);
      expect(retried.entries.single.lastError, isNull);
      expect(retried.activity.last.type, POSOrderSaveOutboxActivityType.retried);
    });

    test('retains only the newest fifty activity events', () {
      var state = outbox;
      for (var i = 0; i < 60; i++) {
        state = state.enqueue(
          POSOrderPayloadEnvelope(
            schemaVersion: posOrderPayloadSchemaVersion,
            idempotencyKey: 'key-$i',
            source: 'test',
            preparedAt: DateTime.utc(2026, 12, 13),
            payload: {'id': 'order-$i'},
          ),
        );
      }

      expect(state.activity, hasLength(POSOrderSaveOutbox.activityLimit));
    });
  });
}
