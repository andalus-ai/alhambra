import 'dart:async';
import 'dart:math';

import 'package:alhambra_network/alhambra_network.dart';
import 'package:test/test.dart';

final class _ReconnectSocket implements WebSocketClient {
  _ReconnectSocket({this.failConnect = false});

  final bool failConnect;
  final StreamController<WebSocketEvent> controller =
      StreamController<WebSocketEvent>.broadcast(sync: true);

  @override
  Stream<WebSocketEvent> get events => controller.stream;

  @override
  Future<void> connect(String url) async {
    if (failConnect) throw StateError('temporary connection failure');
    controller.add(const WebSocketConnected());
    scheduleMicrotask(() {
      controller.add(WebSocketMessage(
        const JsonRealtimeMessageCodec().encode(RealtimeMessage(
          messageId: 'ready',
          kind: RealtimeSystemMessageKind.ready,
          sentAt: DateTime.utc(2026),
          payload: {'protocol_version': realtimeProtocolVersion},
        )),
      ));
    });
  }

  @override
  Future<void> send(Object message) async {}

  @override
  Future<void> close() async {
    await controller.close();
  }
}

final class _FixedRandom implements Random {
  _FixedRandom(this.value);
  final double value;

  @override
  bool nextBool() => value >= 0.5;

  @override
  double nextDouble() => value;

  @override
  int nextInt(int max) => (value * max).floor();
}

void main() {
  group('RealtimeReconnectManager', () {
    test('creates a fresh session and retries a transient initial failure',
        () async {
      var created = 0;
      final manager = RealtimeReconnectManager(
        url: 'wss://example.test/realtime',
        sessionFactory: () {
          created++;
          return RealtimeSessionClient(
            socket: _ReconnectSocket(failConnect: created == 1),
            heartbeatInterval: Duration.zero,
          );
        },
        maxReconnectAttempts: 2,
        baseRetryDelay: Duration.zero,
        random: _FixedRandom(0.5),
      );

      await manager.start().timeout(const Duration(seconds: 1));

      expect(created, 2);
      expect(manager.state, RealtimeReconnectState.ready);
      expect(manager.reconnectAttempts, 0);
      await manager.dispose();
    });

    test('does not retry a permanent classified failure', () async {
      var created = 0;
      final manager = RealtimeReconnectManager(
        url: 'wss://example.test/realtime',
        sessionFactory: () {
          created++;
          return RealtimeSessionClient(
            socket: _ReconnectSocket(failConnect: true),
            heartbeatInterval: Duration.zero,
          );
        },
        shouldRetry: (_) => false,
      );

      await expectLater(manager.start(), throwsStateError);
      expect(created, 1);
      expect(manager.state, RealtimeReconnectState.exhausted);
      await manager.dispose();
    });

    test('enforces the reconnect attempt budget', () async {
      var created = 0;
      final manager = RealtimeReconnectManager(
        url: 'wss://example.test/realtime',
        sessionFactory: () {
          created++;
          return RealtimeSessionClient(
            socket: _ReconnectSocket(failConnect: true),
            heartbeatInterval: Duration.zero,
          );
        },
        maxReconnectAttempts: 2,
        baseRetryDelay: Duration.zero,
        random: _FixedRandom(0.5),
      );

      await expectLater(manager.start(), throwsStateError);
      expect(created, 3); // Initial attempt plus two reconnects.
      expect(manager.state, RealtimeReconnectState.exhausted);
      expect(manager.reconnectAttempts, 2);
      await manager.dispose();
    });

    test('stop cancels a pending backoff and prevents another attempt',
        () async {
      var created = 0;
      final manager = RealtimeReconnectManager(
        url: 'wss://example.test/realtime',
        sessionFactory: () {
          created++;
          return RealtimeSessionClient(
            socket: _ReconnectSocket(failConnect: true),
            heartbeatInterval: Duration.zero,
          );
        },
        maxReconnectAttempts: 3,
        baseRetryDelay: const Duration(seconds: 30),
        random: _FixedRandom(1),
      );

      final starting = manager.start();
      await Future<void>.delayed(const Duration(milliseconds: 10));
      await manager.stop();
      await starting.timeout(const Duration(seconds: 1));

      expect(created, 1);
      expect(manager.state, RealtimeReconnectState.disconnected);
      await manager.dispose();
    });

    test('validates retry bounds', () {
      expect(
        () => RealtimeReconnectManager(
          url: 'wss://example.test',
          sessionFactory: () => RealtimeSessionClient(socket: _ReconnectSocket()),
          maxReconnectAttempts: -1,
        ),
        throwsArgumentError,
      );
      expect(
        () => RealtimeReconnectManager(
          url: 'wss://example.test',
          sessionFactory: () => RealtimeSessionClient(socket: _ReconnectSocket()),
          baseRetryDelay: const Duration(seconds: 2),
          maxRetryDelay: const Duration(seconds: 1),
        ),
        throwsArgumentError,
      );
    });
  });
}
