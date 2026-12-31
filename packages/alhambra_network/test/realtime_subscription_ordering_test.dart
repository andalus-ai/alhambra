import 'dart:async';

import 'package:alhambra_network/alhambra_network.dart';
import 'package:test/test.dart';

final class _CheckpointSocket implements WebSocketClient {
  final StreamController<WebSocketEvent> controller =
      StreamController<WebSocketEvent>.broadcast(sync: true);
  final List<RealtimeMessage> sent = [];

  @override
  Stream<WebSocketEvent> get events => controller.stream;

  @override
  Future<void> connect(String url) async =>
      controller.add(const WebSocketConnected());

  @override
  Future<void> send(Object data) async {
    final message = const JsonRealtimeMessageCodec().decode(data as String);
    sent.add(message);
    if (message.kind == RealtimeSubscriptionMessageKind.subscribe) {
      final payload = message.payload!;
      scheduleMicrotask(() => receive(RealtimeMessage(
            messageId: 'ack-${message.messageId}',
            kind: RealtimeSubscriptionMessageKind.acknowledgement,
            sentAt: DateTime.utc(2026),
            payload: {
              'request_id': payload['request_id'],
              'subscription_id': payload['subscription_id'],
              'operation': payload['operation'],
              'accepted': true,
            },
          )));
    }
  }

  @override
  Future<void> close() => controller.close();

  void receive(RealtimeMessage message) {
    controller.add(WebSocketMessage(
      const JsonRealtimeMessageCodec().encode(message),
    ));
  }
}

final class _MemoryCheckpointStore
    implements RealtimeSubscriptionCheckpointStore {
  final Map<String, RealtimeSubscriptionCheckpoint> values = {};

  @override
  Future<RealtimeSubscriptionCheckpoint?> load(String subscriptionId) async =>
      values[subscriptionId];

  @override
  Future<void> save(
    String subscriptionId,
    RealtimeSubscriptionCheckpoint checkpoint,
  ) async {
    values[subscriptionId] = checkpoint;
  }
}

Future<RealtimeSessionClient> _ready(_CheckpointSocket socket) async {
  final session = RealtimeSessionClient(
    socket: socket,
    heartbeatInterval: Duration.zero,
  );
  final connecting = session.connect('wss://example.test/realtime');
  await Future<void>.delayed(Duration.zero);
  socket.receive(RealtimeMessage(
    messageId: 'ready',
    kind: RealtimeSystemMessageKind.ready,
    sentAt: DateTime.utc(2026),
    payload: {'protocol_version': realtimeProtocolVersion},
  ));
  await connecting;
  return session;
}

RealtimeMessage _event(int sequence, {String? cursor, String id = 'events'}) =>
    RealtimeMessage(
      messageId: 'event-$sequence',
      kind: RealtimeSubscriptionMessageKind.event,
      sentAt: DateTime.utc(2026),
      sequence: sequence,
      payload: {
        'subscription_id': id,
        if (cursor != null) 'cursor': cursor,
      },
    );

void main() {
  group('Realtime subscription ordering and checkpoints', () {
    test('forwards only next sequence and suppresses committed duplicates',
        () async {
      final socket = _CheckpointSocket();
      final session = await _ready(socket);
      final store = _MemoryCheckpointStore();
      final coordinator = RealtimeSubscriptionCoordinator(
        checkpointStore: store,
      );
      final received = <RealtimeSubscriptionEvent>[];
      final sub = coordinator.events.listen(received.add);
      await coordinator.subscribe(const RealtimeSubscription(
        id: 'events',
        selector: 'tenant.events',
      ));
      await coordinator.attach(session);

      socket.receive(_event(1, cursor: 'c1'));
      await Future<void>.delayed(Duration.zero);
      expect(received, hasLength(1));
      expect(coordinator.checkpointFor('events'), isNull);

      await coordinator.commitEvent(received.single);
      socket.receive(_event(1, cursor: 'c1'));
      socket.receive(_event(2, cursor: 'c2'));
      await Future<void>.delayed(Duration.zero);

      expect(received.map((event) => event.sequence), [1, 2]);
      expect(store.values['events']?.sequence, 1);
      await coordinator.commitEvent(received.last);
      expect(store.values['events']?.sequence, 2);

      await sub.cancel();
      await coordinator.dispose();
      await session.dispose();
    });

    test('reports sequence gaps and does not forward the gapped event',
        () async {
      final socket = _CheckpointSocket();
      final session = await _ready(socket);
      final coordinator = RealtimeSubscriptionCoordinator();
      final received = <RealtimeSubscriptionEvent>[];
      final gaps = <RealtimeSubscriptionGap>[];
      final eventSub = coordinator.events.listen(received.add);
      final gapSub = coordinator.gaps.listen(gaps.add);
      await coordinator.subscribe(const RealtimeSubscription(
        id: 'events',
        selector: 'tenant.events',
      ));
      await coordinator.attach(session);

      socket.receive(_event(2));
      await Future<void>.delayed(Duration.zero);

      expect(received, isEmpty);
      expect(gaps, hasLength(1));
      expect(gaps.single.expectedSequence, 1);
      expect(gaps.single.receivedSequence, 2);

      await gapSub.cancel();
      await eventSub.cancel();
      await coordinator.dispose();
      await session.dispose();
    });

    test('resume sends only the last committed checkpoint when enabled',
        () async {
      final socket = _CheckpointSocket();
      final session = await _ready(socket);
      final store = _MemoryCheckpointStore()
        ..values['events'] = const RealtimeSubscriptionCheckpoint(
          sequence: 7,
          cursor: 'opaque-cursor',
        );
      final coordinator = RealtimeSubscriptionCoordinator(
        checkpointStore: store,
        supportsServerResume: true,
      );
      await coordinator.subscribe(const RealtimeSubscription(
        id: 'events',
        selector: 'tenant.events',
      ));
      await coordinator.attach(session);

      final request = socket.sent.singleWhere((message) =>
          message.kind == RealtimeSubscriptionMessageKind.subscribe);
      expect(request.payload?['resume_after_sequence'], 7);
      expect(request.payload?['resume_cursor'], 'opaque-cursor');

      await coordinator.dispose();
      await session.dispose();
    });

    test('does not send resume metadata unless explicitly enabled', () async {
      final socket = _CheckpointSocket();
      final session = await _ready(socket);
      final store = _MemoryCheckpointStore()
        ..values['events'] = const RealtimeSubscriptionCheckpoint(sequence: 7);
      final coordinator = RealtimeSubscriptionCoordinator(
        checkpointStore: store,
      );
      await coordinator.subscribe(const RealtimeSubscription(
        id: 'events',
        selector: 'tenant.events',
      ));
      await coordinator.attach(session);

      final request = socket.sent.singleWhere((message) =>
          message.kind == RealtimeSubscriptionMessageKind.subscribe);
      expect(
        request.payload,
        isNot(containsPair('resume_after_sequence', anything)),
      );

      await coordinator.dispose();
      await session.dispose();
    });

    test('rejects malformed or missing sequence metadata', () async {
      final socket = _CheckpointSocket();
      final session = await _ready(socket);
      final coordinator = RealtimeSubscriptionCoordinator();
      final issues = <RealtimeSubscriptionOrderingIssue>[];
      final issueSub = coordinator.orderingIssues.listen(issues.add);
      await coordinator.subscribe(const RealtimeSubscription(
        id: 'events',
        selector: 'tenant.events',
      ));
      await coordinator.attach(session);

      socket.receive(RealtimeMessage(
        messageId: 'missing-sequence',
        kind: RealtimeSubscriptionMessageKind.event,
        sentAt: DateTime.utc(2026),
        payload: const {'subscription_id': 'events'},
      ));
      await Future<void>.delayed(Duration.zero);

      expect(issues, hasLength(1));
      expect(issues.single.reason, contains('sequence'));

      await issueSub.cancel();
      await coordinator.dispose();
      await session.dispose();
    });
  });
}
