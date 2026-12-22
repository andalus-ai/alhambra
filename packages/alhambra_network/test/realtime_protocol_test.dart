import 'package:alhambra_network/alhambra_network.dart';
import 'package:test/test.dart';

void main() {
  group('JsonRealtimeMessageCodec', () {
    const codec = JsonRealtimeMessageCodec();

    RealtimeMessage sample() => RealtimeMessage(
          messageId: 'msg-1',
          kind: 'commerce.order.status_changed',
          sentAt: DateTime.utc(2026, 12, 22),
          schemaId: 'commerce.order.status_changed',
          schemaVersion: 1,
          correlationId: 'corr-1',
          payload: const {'order_id': 'order-1', 'status': 'ready'},
          extensions: const {'trace.vendor': 'trace-1'},
        );

    test('round trips a versioned envelope', () {
      final decoded = codec.decode(codec.encode(sample()));
      expect(decoded.protocolVersion, realtimeProtocolVersion);
      expect(decoded.messageId, 'msg-1');
      expect(decoded.kind, 'commerce.order.status_changed');
      expect(decoded.correlationId, 'corr-1');
      expect(decoded.schemaVersion, 1);
      expect(decoded.payload?['status'], 'ready');
      expect(decoded.extensions['trace.vendor'], 'trace-1');
    });

    test('preserves opaque sequence metadata', () {
      final message = RealtimeMessage(
        messageId: 'msg-2',
        kind: 'event.delivery',
        sentAt: DateTime.utc(2026),
        sequence: 'opaque-cursor',
        payload: null,
      );
      expect(codec.decode(codec.encode(message)).sequence, 'opaque-cursor');
    });

    test('rejects unsupported protocol versions with a stable code', () {
      expect(
        () => codec.decode(
          '{"protocol_version":2,"message_id":"m","kind":"x",'
          '"sent_at":"2026-12-22T00:00:00Z","payload":null}',
        ),
        throwsA(
          isA<RealtimeProtocolException>().having(
            (error) => error.code,
            'code',
            RealtimeProtocolErrorCode.unsupportedVersion,
          ),
        ),
      );
    });

    test('rejects malformed envelopes without leaking source payload', () {
      expect(
        () => codec.decode('{"password":"do-not-echo"}'),
        throwsA(
          isA<RealtimeProtocolException>().having(
            (error) => error.code,
            'code',
            RealtimeProtocolErrorCode.malformedEnvelope,
          ),
        ),
      );
    });

    test('rejects invalid constructor identifiers', () {
      expect(
        () => RealtimeMessage(
          messageId: ' ',
          kind: 'event',
          sentAt: DateTime.utc(2026),
          payload: null,
        ),
        throwsArgumentError,
      );
    });
  });

  group('RealtimeDispatcher', () {
    test('dispatches handlers in registration order', () async {
      final dispatcher = RealtimeDispatcher();
      final calls = <String>[];
      dispatcher.register('event.test', (_) async { calls.add('first'); });
      dispatcher.register('event.test', (_) async { calls.add('second'); });

      await dispatcher.dispatch(
        RealtimeMessage(
          messageId: 'm-1',
          kind: 'event.test',
          sentAt: DateTime.utc(2026),
          payload: null,
        ),
      );
      expect(calls, ['first', 'second']);
    });

    test('registration disposer is idempotent', () async {
      final dispatcher = RealtimeDispatcher();
      var calls = 0;
      final dispose = dispatcher.register('event.test', (_) async { calls++; });
      dispose();
      dispose();
      expect(dispatcher.registeredHandlerCount, 0);
      expect(
        () => dispatcher.dispatch(
          RealtimeMessage(
            messageId: 'm-1',
            kind: 'event.test',
            sentAt: DateTime.utc(2026),
            payload: null,
          ),
        ),
        throwsA(isA<RealtimeProtocolException>()),
      );
      expect(calls, 0);
    });

    test('dispose prevents future dispatch and registration', () {
      final dispatcher = RealtimeDispatcher();
      dispatcher.dispose();
      expect(
        () => dispatcher.register('event.test', (_) async {}),
        throwsStateError,
      );
    });
  });

  group('RealtimeSubscriptionRegistry', () {
    test('adds, lists and removes subscription intent', () {
      final registry = RealtimeSubscriptionRegistry();
      const subscription = RealtimeSubscription(
        id: 'sub-1',
        selector: 'commerce.orders',
      );
      registry.add(subscription);
      expect(registry.length, 1);
      expect(registry['sub-1'], subscription);
      expect(registry.remove('sub-1'), isTrue);
      expect(registry.remove('sub-1'), isFalse);
    });

    test('rejects conflicting reuse of subscription id', () {
      final registry = RealtimeSubscriptionRegistry();
      registry.add(const RealtimeSubscription(
        id: 'sub-1',
        selector: 'commerce.orders',
      ));
      expect(
        () => registry.add(const RealtimeSubscription(
          id: 'sub-1',
          selector: 'finance.payments',
        )),
        throwsStateError,
      );
    });

    test('dispose clears registry and prevents mutation', () {
      final registry = RealtimeSubscriptionRegistry();
      registry.add(const RealtimeSubscription(id: 's', selector: 'x'));
      registry.dispose();
      expect(registry.length, 0);
      expect(
        () => registry.add(const RealtimeSubscription(id: 's2', selector: 'x')),
        throwsStateError,
      );
    });
  });
}
