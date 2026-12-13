import 'dart:convert';
import 'dart:io';

import 'package:alhambra_commerce_pos_domain/alhambra_commerce_pos_domain.dart';
import 'package:test/test.dart';

void main() {
  final fixtureFile = File('test/fixtures/pos_order_save_outbox_v1.json');

  group('POSOrderSaveOutboxCodec v1 compatibility', () {
    test('decodes the v1 fixture and recovers interrupted sends', () {
      final fixture = jsonDecode(fixtureFile.readAsStringSync()) as Map<String, dynamic>;
      final restored = const POSOrderSaveOutboxCodec().decode(
        Map<String, Object?>.from(fixture),
      );
      expect(posOrderSaveOutboxSchemaVersion, 'kaysir.pos.order_outbox.v1');
      expect(restored.entries, hasLength(2));
      expect(restored.entries.map((entry) => entry.status), [
        POSOrderSaveOutboxStatus.pending,
        POSOrderSaveOutboxStatus.pending,
      ]);
      expect(restored.entries.map((entry) => entry.attempts), [2, 1]);
      expect(restored.activity, hasLength(4));
      expect(restored.activity.last.type, POSOrderSaveOutboxActivityType.clearedSent);
    });

    test('round-trips the exact persisted shape when recovery is disabled', () {
      final fixture = jsonDecode(fixtureFile.readAsStringSync()) as Map<String, dynamic>;
      const codec = POSOrderSaveOutboxCodec();
      final restored = codec.decode(
        Map<String, Object?>.from(fixture),
        resetInFlight: false,
      );
      expect(codec.encode(
        restored,
        encodedAt: DateTime.parse('2026-12-12T10:00:00.000Z'),
      ), fixture);
    });

    test('rejects corrupt counts, unknown statuses and non-string map keys', () {
      final fixture = jsonDecode(fixtureFile.readAsStringSync()) as Map<String, dynamic>;
      final badCount = Map<String, Object?>.from(fixture)..['entryCount'] = 7;
      expect(() => const POSOrderSaveOutboxCodec().decode(badCount), throwsFormatException);

      final badStatus = jsonDecode(fixtureFile.readAsStringSync()) as Map<String, dynamic>;
      (badStatus['entries'] as List).first['status'] = 'unknown';
      expect(
        () => const POSOrderSaveOutboxCodec().decode(Map<String, Object?>.from(badStatus)),
        throwsFormatException,
      );

      final badPayload = jsonDecode(fixtureFile.readAsStringSync()) as Map<String, dynamic>;
      final firstEnvelope = (badPayload['entries'] as List).first['envelope'] as Map;
      firstEnvelope['payload'] = {1: 'invalid'};
      expect(
        () => const POSOrderSaveOutboxCodec().decode(Map<String, Object?>.from(badPayload)),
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
