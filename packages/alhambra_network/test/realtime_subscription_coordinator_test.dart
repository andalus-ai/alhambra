import 'dart:async';

import 'package:alhambra_network/alhambra_network.dart';
import 'package:test/test.dart';

final class _SubscriptionCheckpointStore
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

final class _SubscriptionSocket implements WebSocketClient {
  _SubscriptionSocket({this.accept = true, this.recovery});

  final bool accept;
  final Map<String, Object?>? recovery;
  final StreamController<WebSocketEvent> controller =
      StreamController<WebSocketEvent>.broadcast(sync: true);
  final List<RealtimeMessage> sent = [];

  @override
  Stream<WebSocketEvent> get events => controller.stream;

  @override
  Future<void> connect(String url) async {
    controller.add(const WebSocketConnected());
  }

  @override
  Future<void> send(Object data) async {
    final message = const JsonRealtimeMessageCodec().decode(data as String);
    sent.add(message);
    if (message.kind == RealtimeSubscriptionMessageKind.subscribe ||
        message.kind == RealtimeSubscriptionMessageKind.unsubscribe) {
      final payload = message.payload!;
      scheduleMicrotask(() => receive(RealtimeMessage(
            messageId: 'ack-${message.messageId}',
            kind: RealtimeSubscriptionMessageKind.acknowledgement,
            sentAt: DateTime.utc(2026),
            payload: {
              'request_id': payload['request_id'],
              'subscription_id': payload['subscription_id'],
              'operation': payload['operation'],
              'accepted': accept,
              if (!accept) 'error_code': 'subscription.denied',
              if (recovery != null) 'recovery': recovery,
            },
          )));
    }
  }

  @override
  Future<void> close() async {
    await controller.close();
  }

  void receive(RealtimeMessage message) {
    controller.add(WebSocketMessage(
      const JsonRealtimeMessageCodec().encode(message),
    ));
  }
}

Future<RealtimeSessionClient> _readySession(_SubscriptionSocket socket) async {
  final session = RealtimeSessionClient(
    socket: socket,
    heartbeatInterval: Duration.zero,
  );
  final connecting = session.connect('wss://example.test/realtime');
  await Future<void>.delayed(Duration.zero);
  socket.receive(RealtimeMessage(
    messageId: 'ready-${DateTime.now().microsecondsSinceEpoch}',
    kind: RealtimeSystemMessageKind.ready,
    sentAt: DateTime.utc(2026),
    payload: {'protocol_version': realtimeProtocolVersion},
  ));
  await connecting;
  return session;
}

void main() {
  group('RealtimeSubscriptionCoordinator', () {
    test('subscribes only after ready and forwards events after ack', () async {
      final socket = _SubscriptionSocket();
      final session = await _readySession(socket);
      final coordinator = RealtimeSubscriptionCoordinator(
        acknowledgementTimeout: const Duration(milliseconds: 100),
      );
      final received = <RealtimeSubscriptionEvent>[];
      final eventSubscription = coordinator.events.listen(received.add);
      await coordinator.attach(session);

      await coordinator.subscribe(const RealtimeSubscription(
        id: 'orders',
        selector: 'tenant.orders',
      ));

      final subscribeRequest = socket.sent.singleWhere((message) =>
          message.kind == RealtimeSubscriptionMessageKind.subscribe);
      expect(subscribeRequest.schemaId, RealtimeSubscriptionProtocol.schemaId);
      expect(subscribeRequest.schemaVersion,
          RealtimeSubscriptionProtocol.schemaVersion);
      socket.receive(RealtimeMessage(
        messageId: 'event-1',
        kind: RealtimeSubscriptionMessageKind.event,
        sequence: 1,
        sentAt: DateTime.utc(2026),
        payload: const {'subscription_id': 'orders', 'order_id': 'o-1'},
      ));
      await Future<void>.delayed(Duration.zero);

      expect(received, hasLength(1));
      expect(received.single.subscription.id, 'orders');
      await received.single.commit();
      expect(
        (await coordinator.checkpointFor('orders'))?.sequence,
        1,
      );
      await eventSubscription.cancel();
      await coordinator.dispose();
      await session.dispose();
    });



    test('publishes typed recovery metadata from subscribe acknowledgement',
        () async {
      final socket = _SubscriptionSocket(recovery: const {
        'status': 'replaying',
        'requested_after_sequence': 4,
        'replay_through_sequence': 9,
        'stream_head_sequence': 9,
      });
      final session = await _readySession(socket);
      final coordinator = RealtimeSubscriptionCoordinator(
        acknowledgementTimeout: const Duration(milliseconds: 100),
      );
      final acknowledgements = <RealtimeSubscriptionAcknowledgement>[];
      final acknowledgementSubscription =
          coordinator.acknowledgements.listen(acknowledgements.add);
      await coordinator.attach(session);
      await coordinator.subscribe(const RealtimeSubscription(
        id: 'orders',
        selector: 'tenant.orders',
      ));
      await Future<void>.delayed(Duration.zero);

      expect(acknowledgements, hasLength(1));
      expect(
        acknowledgements.single.recovery?.status,
        RealtimeSubscriptionRecoveryStatus.replaying,
      );
      expect(
        acknowledgements.single.recovery?.replayThroughSequence,
        9,
      );

      await acknowledgementSubscription.cancel();
      await coordinator.dispose();
      await session.dispose();
    });


    test('surfaces replay-complete and recovery-required protocol messages',
        () async {
      final socket = _SubscriptionSocket();
      final session = await _readySession(socket);
      final coordinator = RealtimeSubscriptionCoordinator(
        acknowledgementTimeout: const Duration(milliseconds: 100),
      );
      final barriers = <RealtimeSubscriptionReplayComplete>[];
      final recovery = <RealtimeSubscriptionRecoveryRequired>[];
      final barrierSubscription =
          coordinator.replayCompletions.listen(barriers.add);
      final recoverySubscription =
          coordinator.recoveryRequirements.listen(recovery.add);
      await coordinator.attach(session);
      await coordinator.subscribe(const RealtimeSubscription(
        id: 'orders',
        selector: 'tenant.orders',
      ));

      socket.receive(RealtimeMessage(
        messageId: 'replay-complete',
        kind: RealtimeSubscriptionProtocol.replayComplete,
        sentAt: DateTime.utc(2026),
        payload: const {
          'subscription_id': 'orders',
          'replayed_through_sequence': 8,
          'stream_head_sequence': 8,
        },
      ));
      socket.receive(RealtimeMessage(
        messageId: 'recovery-required',
        kind: RealtimeSubscriptionProtocol.recoveryRequired,
        sentAt: DateTime.utc(2026),
        payload: const {
          'subscription_id': 'orders',
          'recovery': {
            'status': 'cursor_expired',
            'requested_after_sequence': 3,
            'earliest_available_sequence': 10,
            'stream_head_sequence': 18,
            'error_code': 'subscription.cursor_expired',
          },
        },
      ));
      await Future<void>.delayed(Duration.zero);

      expect(barriers, hasLength(1));
      expect(barriers.single.replayedThroughSequence, 8);
      expect(recovery, hasLength(1));
      expect(
        recovery.single.recovery.status,
        RealtimeSubscriptionRecoveryStatus.cursorExpired,
      );

      await barrierSubscription.cancel();
      await recoverySubscription.cancel();
      await coordinator.dispose();
      await session.dispose();
    });

    test('sends the last committed position in the versioned resume object',
        () async {
      final socket = _SubscriptionSocket();
      final session = await _readySession(socket);
      final store = _SubscriptionCheckpointStore()
        ..values['orders'] = RealtimeSubscriptionCheckpoint(
          subscriptionId: 'orders',
          sequence: 42,
          cursor: 'opaque-cursor',
        );
      final coordinator = RealtimeSubscriptionCoordinator(
        checkpointTracker: RealtimeEventCheckpointTracker(store: store),
        supportsServerResume: true,
        acknowledgementTimeout: const Duration(milliseconds: 100),
      );
      await coordinator.subscribe(const RealtimeSubscription(
        id: 'orders',
        selector: 'tenant.orders',
      ));
      await coordinator.attach(session);

      final request = socket.sent.singleWhere((message) =>
          message.kind == RealtimeSubscriptionMessageKind.subscribe);
      final resume = request.payload?['resume'];
      expect(resume, isA<Map<String, Object?>>());
      final position = RealtimeSubscriptionResumePosition.fromJson(
        Map<String, Object?>.from(resume! as Map),
      );
      expect(position.afterSequence, 42);
      expect(position.cursor, 'opaque-cursor');

      await coordinator.dispose();
      await session.dispose();
    });

    test('restores desired subscription intent on a fresh session', () async {
      final coordinator = RealtimeSubscriptionCoordinator(
        acknowledgementTimeout: const Duration(milliseconds: 100),
      );
      const desired = RealtimeSubscription(
        id: 'inventory',
        selector: 'warehouse.inventory',
      );
      await coordinator.subscribe(desired);

      final firstSocket = _SubscriptionSocket();
      final firstSession = await _readySession(firstSocket);
      await coordinator.attach(firstSession);
      expect(
        firstSocket.sent.where((message) =>
            message.kind == RealtimeSubscriptionMessageKind.subscribe),
        hasLength(1),
      );

      await coordinator.detach();
      final secondSocket = _SubscriptionSocket();
      final secondSession = await _readySession(secondSocket);
      await coordinator.attach(secondSession);
      expect(
        secondSocket.sent.where((message) =>
            message.kind == RealtimeSubscriptionMessageKind.subscribe),
        hasLength(1),
      );

      await coordinator.dispose();
      await firstSession.dispose();
      await secondSession.dispose();
    });

    test('retains desired intent when the server rejects subscribe', () async {
      final socket = _SubscriptionSocket(accept: false);
      final session = await _readySession(socket);
      final coordinator = RealtimeSubscriptionCoordinator(
        acknowledgementTimeout: const Duration(milliseconds: 100),
      );
      await coordinator.attach(session);

      await expectLater(
        coordinator.subscribe(const RealtimeSubscription(
          id: 'restricted',
          selector: 'private.records',
        )),
        throwsA(isA<RealtimeSubscriptionException>()),
      );
      expect(coordinator.registry['restricted'], isNotNull);

      await coordinator.dispose();
      await session.dispose();
    });

    test('unsubscribe removes intent only after acknowledgement', () async {
      final socket = _SubscriptionSocket();
      final session = await _readySession(socket);
      final coordinator = RealtimeSubscriptionCoordinator(
        acknowledgementTimeout: const Duration(milliseconds: 100),
      );
      await coordinator.attach(session);
      await coordinator.subscribe(const RealtimeSubscription(
        id: 'alerts',
        selector: 'tenant.alerts',
      ));

      expect(await coordinator.unsubscribe('alerts'), isTrue);
      expect(coordinator.registry['alerts'], isNull);
      expect(
        socket.sent.map((message) => message.kind),
        contains(RealtimeSubscriptionMessageKind.unsubscribe),
      );

      await coordinator.dispose();
      await session.dispose();
    });
  });
}
