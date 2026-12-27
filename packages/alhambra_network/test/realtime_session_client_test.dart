import 'dart:async';

import 'package:alhambra_network/alhambra_network.dart';
import 'package:test/test.dart';

final class _Socket implements WebSocketClient {
  final StreamController<WebSocketEvent> controller =
      StreamController<WebSocketEvent>.broadcast();
  final List<String> sent = [];
  bool closed = false;
  bool connectCompletes = true;

  @override
  Stream<WebSocketEvent> get events => controller.stream;

  @override
  Future<void> connect(String url) async {
    if (connectCompletes) controller.add(const WebSocketConnected());
  }

  @override
  Future<void> send(Object message) async => sent.add(message.toString());

  @override
  Future<void> close() async {
    closed = true;
  }

  void receive(RealtimeMessage message) {
    controller.add(WebSocketMessage(const JsonRealtimeMessageCodec().encode(message)));
  }

  RealtimeMessage sentMessage(int index) =>
      const JsonRealtimeMessageCodec().decode(sent[index]);
}

RealtimeMessage _systemMessage(String kind, Map<String, Object?> payload) =>
    RealtimeMessage(
      messageId: 'server-${DateTime.now().microsecondsSinceEpoch}',
      kind: kind,
      sentAt: DateTime.now().toUtc(),
      payload: payload,
    );

void main() {
  group('RealtimeSessionClient', () {
    test('waits for system.ready before reporting ready', () async {
      final socket = _Socket();
      final session = RealtimeSessionClient(
        socket: socket,
        heartbeatInterval: Duration.zero,
      );
      final events = <RealtimeSessionEvent>[];
      final subscription = session.events.listen(events.add);

      final connecting = session.connect('wss://example.test/realtime');
      await Future<void>.delayed(Duration.zero);

      expect(session.state, RealtimeSessionState.negotiating);
      expect(socket.sent, hasLength(1));
      expect(socket.sentMessage(0).kind, RealtimeSystemMessageKind.hello);
      expect(
        socket.sentMessage(0).payload?['supported_protocol_versions'],
        [realtimeProtocolVersion],
      );

      socket.receive(_systemMessage(RealtimeSystemMessageKind.ready, {
        'protocol_version': realtimeProtocolVersion,
      }));
      await connecting;

      expect(session.state, RealtimeSessionState.ready);
      expect(events.whereType<RealtimeSessionReady>(), hasLength(1));

      await session.close();
      await subscription.cancel();
      await session.dispose();
    });

    test('blocks application sends until negotiation completes', () async {
      final socket = _Socket();
      final session = RealtimeSessionClient(socket: socket);

      final connecting = session.connect('ws://example.test/realtime');
      await Future<void>.delayed(Duration.zero);
      final message = RealtimeMessage(
        messageId: 'app-1',
        kind: 'commerce.order.updated',
        sentAt: DateTime.utc(2026),
        payload: const {'order_id': 'o-1'},
      );
      await expectLater(session.send(message), throwsStateError);
      await session.close();
      await expectLater(connecting, throwsStateError);
      await session.dispose();
    });

    test('rejects unsupported server protocol selection', () async {
      final socket = _Socket();
      final session = RealtimeSessionClient(
        socket: socket,
        heartbeatInterval: Duration.zero,
      );
      final connecting = session.connect('ws://example.test/realtime');
      await Future<void>.delayed(Duration.zero);

      socket.receive(_systemMessage(RealtimeSystemMessageKind.ready, {
        'protocol_version': 99,
      }));

      await expectLater(connecting, throwsStateError);
      expect(session.state, RealtimeSessionState.failed);
      expect(socket.closed, isTrue);
      await session.dispose();
    });

    test('fails when handshake does not complete before deadline', () async {
      final socket = _Socket();
      final session = RealtimeSessionClient(
        socket: socket,
        handshakeTimeout: const Duration(milliseconds: 10),
        heartbeatInterval: Duration.zero,
      );

      await expectLater(
        session.connect('ws://example.test/realtime'),
        throwsA(isA<TimeoutException>()),
      );
      expect(session.state, RealtimeSessionState.failed);
      expect(socket.closed, isTrue);
      await session.dispose();
    });

    test('answers server ping with matching pong id', () async {
      final socket = _Socket();
      final session = RealtimeSessionClient(
        socket: socket,
        heartbeatInterval: Duration.zero,
      );
      final connecting = session.connect('ws://example.test/realtime');
      await Future<void>.delayed(Duration.zero);
      socket.receive(_systemMessage(RealtimeSystemMessageKind.ready, {
        'protocol_version': realtimeProtocolVersion,
      }));
      await connecting;

      socket.receive(_systemMessage(RealtimeSystemMessageKind.ping, {
        'ping_id': 'server-ping-1',
      }));
      await Future<void>.delayed(Duration.zero);

      expect(socket.sentMessage(1).kind, RealtimeSystemMessageKind.pong);
      expect(socket.sentMessage(1).payload?['ping_id'], 'server-ping-1');
      await session.dispose();
    });


    test('fails when client heartbeat receives no matching pong', () async {
      final socket = _Socket();
      final session = RealtimeSessionClient(
        socket: socket,
        handshakeTimeout: const Duration(seconds: 1),
        heartbeatInterval: const Duration(milliseconds: 5),
        heartbeatTimeout: const Duration(milliseconds: 10),
      );
      final failure = Completer<RealtimeSessionFailure>();
      final subscription = session.events
          .where((event) => event is RealtimeSessionFailure)
          .listen((event) => failure.complete(event as RealtimeSessionFailure));

      final connecting = session.connect('ws://example.test/realtime');
      await Future<void>.delayed(Duration.zero);
      socket.receive(_systemMessage(RealtimeSystemMessageKind.ready, {
        'protocol_version': realtimeProtocolVersion,
      }));
      await connecting;

      await failure.future.timeout(const Duration(seconds: 1));
      expect(session.state, RealtimeSessionState.failed);
      expect(socket.sentMessage(1).kind, RealtimeSystemMessageKind.ping);

      await subscription.cancel();
      await session.dispose();
    });

    test('emits application messages after readiness', () async {
      final socket = _Socket();
      final session = RealtimeSessionClient(
        socket: socket,
        heartbeatInterval: Duration.zero,
      );
      final received = <RealtimeMessage>[];
      final subscription = session.events
          .where((event) => event is RealtimeSessionMessage)
          .listen((event) => received.add((event as RealtimeSessionMessage).message));

      final connecting = session.connect('ws://example.test/realtime');
      await Future<void>.delayed(Duration.zero);
      socket.receive(_systemMessage(RealtimeSystemMessageKind.ready, {
        'protocol_version': realtimeProtocolVersion,
      }));
      await connecting;

      socket.receive(RealtimeMessage(
        messageId: 'event-1',
        kind: 'commerce.order.updated',
        sentAt: DateTime.utc(2026),
        payload: const {'order_id': 'o-1'},
      ));
      await Future<void>.delayed(Duration.zero);

      expect(received.single.messageId, 'event-1');
      await subscription.cancel();
      await session.dispose();
    });
    test('fails closed when an inbound frame exceeds the byte limit', () async {
      final socket = _Socket();
      final session = RealtimeSessionClient(
        socket: socket,
        heartbeatInterval: Duration.zero,
        maxInboundFrameBytes: 256,
      );
      final failure = Completer<RealtimeSessionFailure>();
      final subscription = session.events
          .where((event) => event is RealtimeSessionFailure)
          .listen((event) => failure.complete(event as RealtimeSessionFailure));

      final connecting = session.connect('ws://example.test/realtime');
      await Future<void>.delayed(Duration.zero);
      socket.receive(_systemMessage(RealtimeSystemMessageKind.ready, {
        'protocol_version': realtimeProtocolVersion,
      }));
      await connecting;

      socket.receive(RealtimeMessage(
        messageId: 'oversized',
        kind: 'test.large',
        sentAt: DateTime.utc(2026),
        payload: {'value': List<String>.filled(512, 'x').join()},
      ));

      await failure.future.timeout(const Duration(seconds: 1));
      expect(session.state, RealtimeSessionState.failed);
      expect(socket.closed, isTrue);
      await subscription.cancel();
      await session.dispose();
    });
  });
}
