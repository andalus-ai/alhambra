import 'dart:async';

import 'package:alhambra_layout_collaboration/layout_collaboration.dart';
import 'package:test/test.dart';

void main() {
  final now = DateTime.utc(2026, 12, 19);
  final presence = LayoutEditorPresence(
    participantId: 'person',
    sessionId: 'session',
    displayName: 'Editor',
    lastSeenAt: now,
  );

  late _SequencedGateway gateway;
  late LayoutCollaborationSession session;

  setUp(() {
    gateway = _SequencedGateway();
    session = LayoutCollaborationSession(
      gateway: gateway,
      participantId: 'person',
      sessionId: 'session',
    );
  });

  tearDown(() async {
    await session.close();
    await gateway.dispose();
  });

  test('buffers events until snapshot checkpoint is installed', () async {
    final pending = Completer<LayoutCollaborationSequencedSnapshot>();
    gateway.pendingSnapshot = pending;
    final received = <LayoutCollaborationChange>[];
    final subscription = session.changes.listen(received.add);

    final connecting = session.connect(
      documentId: 'doc',
      initialPresence: presence,
    );
    gateway.events.add(_event(1, 'one', now));
    pending.complete(_snapshot('doc', 0, now));
    await connecting;
    await Future<void>.delayed(Duration.zero);

    expect(received.map((event) => event.changeId), ['one']);
    expect(session.state, LayoutCollaborationConnectionState.connected);
    await subscription.cancel();
  });

  test('discards buffered events already represented by snapshot', () async {
    final pending = Completer<LayoutCollaborationSequencedSnapshot>();
    gateway.pendingSnapshot = pending;
    final received = <LayoutCollaborationChange>[];
    final subscription = session.changes.listen(received.add);

    final connecting = session.connect(
      documentId: 'doc',
      initialPresence: presence,
    );
    gateway.events.add(_event(1, 'already-in-snapshot', now));
    pending.complete(_snapshot('doc', 1, now));
    await connecting;
    await Future<void>.delayed(Duration.zero);

    expect(received, isEmpty);
    expect(session.state, LayoutCollaborationConnectionState.connected);
    await subscription.cancel();
  });

  test('ignores delayed events already covered by installed checkpoint', () async {
    gateway.pendingSnapshot = Completer<LayoutCollaborationSequencedSnapshot>()
      ..complete(_snapshot('doc', 4, now));
    await session.connect(documentId: 'doc', initialPresence: presence);
    final received = <LayoutCollaborationChange>[];
    final subscription = session.changes.listen(received.add);

    gateway.events.add(_event(4, 'covered', now));
    gateway.events.add(_event(5, 'next', now));
    await Future<void>.delayed(Duration.zero);

    expect(received.map((event) => event.changeId), ['next']);
    expect(session.state, LayoutCollaborationConnectionState.connected);
    await subscription.cancel();
  });

  test('emits contiguous events and ignores exact duplicates', () async {
    await session.connect(documentId: 'doc', initialPresence: presence);
    final received = <LayoutCollaborationChange>[];
    final subscription = session.changes.listen(received.add);

    final first = _event(1, 'one', now);
    gateway.events.add(first);
    gateway.events.add(first);
    gateway.events.add(_event(2, 'two', now));
    await Future<void>.delayed(Duration.zero);

    expect(received.map((event) => event.changeId), ['one', 'two']);
    expect(session.state, LayoutCollaborationConnectionState.connected);
    await subscription.cancel();
  });

  test('gap stops notification delivery and requires reconnect', () async {
    await session.connect(documentId: 'doc', initialPresence: presence);
    final received = <LayoutCollaborationChange>[];
    final subscription = session.changes.listen(received.add);

    gateway.events.add(_event(2, 'gap', now));
    gateway.events.add(_event(3, 'after-gap', now));
    await Future<void>.delayed(Duration.zero);

    expect(received, isEmpty);
    expect(session.state, LayoutCollaborationConnectionState.reconnectRequired);
    await subscription.cancel();
  });
}

LayoutCollaborationSequencedEvent _event(
  int sequence,
  String changeId,
  DateTime now,
) =>
    LayoutCollaborationSequencedEvent(
      sequence: sequence,
      change: LayoutCollaborationChange(
        changeId: changeId,
        kind: LayoutCollaborationChangeKind.leaseChanged,
        asset: const LayoutMetadataAssetReference(assetId: 'floor', version: 1),
        actorParticipantId: 'someone',
        actorSessionId: 'another-session',
        occurredAt: now,
      ),
    );

LayoutCollaborationSequencedSnapshot _snapshot(
  String documentId,
  int checkpoint,
  DateTime now,
) =>
    LayoutCollaborationSequencedSnapshot(
      presence: LayoutPresenceSnapshot(
        documentId: documentId,
        capturedAt: now,
        participants: const [],
      ),
      eventCheckpoint: checkpoint,
    );

final class _SequencedGateway implements LayoutSequencedCollaborationGateway {
  final StreamController<LayoutCollaborationSequencedEvent> events =
      StreamController<LayoutCollaborationSequencedEvent>.broadcast();
  Completer<LayoutCollaborationSequencedSnapshot>? pendingSnapshot;

  @override
  Stream<LayoutCollaborationSequencedEvent> watchSequencedChanges(
    String documentId,
  ) =>
      events.stream;

  @override
  Future<LayoutCollaborationSequencedSnapshot> loadSequencedSnapshot(
    String documentId,
  ) =>
      pendingSnapshot?.future ?? Future.value(_snapshot(
        documentId,
        0,
        DateTime.utc(2026, 12, 19),
      ));

  @override
  Stream<LayoutCollaborationChange> watchChanges(String documentId) =>
      const Stream<LayoutCollaborationChange>.empty();

  @override
  Future<LayoutPresenceSnapshot> loadPresence(String documentId) async =>
      _snapshot(documentId, 0, DateTime.utc(2026, 12, 19)).presence;

  @override
  Future<void> publishPresence(
    String documentId,
    LayoutEditorPresence presence,
  ) async {}

  @override
  Future<LayoutEditLease?> acquireLease(LayoutEditLeaseRequest request) async =>
      null;

  @override
  Future<LayoutEditLease?> renewLease(
    LayoutEditLease currentLease, {
    required Duration requestedTtl,
  }) async =>
      null;

  @override
  Future<void> releaseLease(LayoutEditLease lease) async {}

  @override
  Future<LayoutEditLease?> readLease(LayoutMetadataAssetReference asset) async =>
      null;

  Future<void> dispose() async {
    if (!events.isClosed) await events.close();
  }
}
