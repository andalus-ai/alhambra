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

  test('reconnect replays missing events and safely hands off buffered live events', () async {
    await session.connect(documentId: 'doc', initialPresence: presence);
    final received = <String>[];
    final subscription = session.changes.listen((event) => received.add(event.changeId));

    gateway.events.add(_event(1, 'one', now));
    await Future<void>.delayed(Duration.zero);
    gateway.events.add(_event(3, 'three-gap', now));
    await Future<void>.delayed(Duration.zero);
    expect(session.state, LayoutCollaborationConnectionState.reconnectRequired);

    final pending = Completer<LayoutCollaborationReplayResult>();
    gateway.pendingReplay = pending;
    final reconnecting = session.reconnect(nowUtc: now);
    await Future<void>.delayed(Duration.zero);
    expect(gateway.replayCalls, 1);

    // This live event overlaps neither the replay range nor the old stream.
    // It must be buffered until replay has established sequence 2.
    gateway.events.add(_event(3, 'three', now));
    pending.complete(LayoutCollaborationReplayResult(
      requestedAfterSequence: 1,
      highWatermark: 2,
      status: LayoutCollaborationReplayStatus.available,
      events: [_event(2, 'two', now)],
    ));
    await reconnecting;
    await Future<void>.delayed(Duration.zero);

    expect(received, ['one', 'two', 'three']);
    expect(session.state, LayoutCollaborationConnectionState.connected);
    await subscription.cancel();
  });

  test('duplicate live event covered by replay watermark is not emitted twice', () async {
    await session.connect(documentId: 'doc', initialPresence: presence);
    final received = <String>[];
    final subscription = session.changes.listen((event) => received.add(event.changeId));

    gateway.events.add(_event(1, 'one', now));
    await Future<void>.delayed(Duration.zero);
    gateway.events.add(_event(3, 'gap', now));
    await Future<void>.delayed(Duration.zero);

    final pending = Completer<LayoutCollaborationReplayResult>();
    gateway.pendingReplay = pending;
    final reconnecting = session.reconnect(nowUtc: now);
    await Future<void>.delayed(Duration.zero);
    gateway.events.add(_event(2, 'two', now));
    pending.complete(LayoutCollaborationReplayResult(
      requestedAfterSequence: 1,
      highWatermark: 2,
      status: LayoutCollaborationReplayStatus.available,
      events: [_event(2, 'two', now)],
    ));
    await reconnecting;
    await Future<void>.delayed(Duration.zero);

    expect(received, ['one', 'two']);
    expect(session.state, LayoutCollaborationConnectionState.connected);
    await subscription.cancel();
  });

  test('expired replay falls back to a fresh atomic snapshot checkpoint', () async {
    await session.connect(documentId: 'doc', initialPresence: presence);
    final received = <String>[];
    final subscription = session.changes.listen((event) => received.add(event.changeId));

    gateway.events.add(_event(1, 'one', now));
    await Future<void>.delayed(Duration.zero);
    gateway.events.add(_event(3, 'gap', now));
    await Future<void>.delayed(Duration.zero);

    gateway.replayResponse = LayoutCollaborationReplayResult(
      requestedAfterSequence: 1,
      highWatermark: 3,
      status: LayoutCollaborationReplayStatus.unavailable,
      events: const [],
    );
    gateway.pendingSnapshot = Completer<LayoutCollaborationSequencedSnapshot>()
      ..complete(_snapshot('doc', 3, now));

    final before = gateway.snapshotLoads;
    await session.reconnect(nowUtc: now);
    await Future<void>.delayed(Duration.zero);

    expect(gateway.snapshotLoads, before + 1);
    expect(received, ['one']);
    expect(session.state, LayoutCollaborationConnectionState.connected);
    await subscription.cancel();
  });

  test('close supersedes pending replay and waits for reconnect to settle', () async {
    await session.connect(documentId: 'doc', initialPresence: presence);
    final received = <String>[];
    final subscription = session.changes.listen((event) => received.add(event.changeId));

    gateway.events.add(_event(1, 'one', now));
    await Future<void>.delayed(Duration.zero);
    gateway.events.add(_event(3, 'gap', now));
    await Future<void>.delayed(Duration.zero);

    final pending = Completer<LayoutCollaborationReplayResult>();
    gateway.pendingReplay = pending;
    final reconnecting = session.reconnect(nowUtc: now);
    await Future<void>.delayed(Duration.zero);
    final closing = session.close();
    expect(session.state, LayoutCollaborationConnectionState.closed);

    pending.complete(LayoutCollaborationReplayResult(
      requestedAfterSequence: 1,
      highWatermark: 2,
      status: LayoutCollaborationReplayStatus.available,
      events: [_event(2, 'two', now)],
    ));
    await expectLater(reconnecting, throwsStateError);
    await closing;

    expect(session.state, LayoutCollaborationConnectionState.closed);
    expect(received, ['one']);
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

final class _SequencedGateway implements LayoutReplayableCollaborationGateway {
  final StreamController<LayoutCollaborationSequencedEvent> events =
      StreamController<LayoutCollaborationSequencedEvent>.broadcast();
  Completer<LayoutCollaborationSequencedSnapshot>? pendingSnapshot;
  Completer<LayoutCollaborationReplayResult>? pendingReplay;
  LayoutCollaborationReplayResult? replayResponse;
  int snapshotLoads = 0;
  int replayCalls = 0;

  @override
  Stream<LayoutCollaborationSequencedEvent> watchSequencedChanges(
    String documentId,
  ) =>
      events.stream;

  @override
  Future<LayoutCollaborationSequencedSnapshot> loadSequencedSnapshot(
    String documentId,
  ) {
    snapshotLoads++;
    return pendingSnapshot?.future ?? Future.value(_snapshot(
        documentId,
        0,
        DateTime.utc(2026, 12, 19),
      ));
  }

  @override
  Future<LayoutCollaborationReplayResult> replaySequencedChanges(
    String documentId, {
    required int afterSequence,
  }) {
    replayCalls++;
    final pending = pendingReplay;
    if (pending != null) return pending.future;
    return Future.value(replayResponse ?? LayoutCollaborationReplayResult(
      requestedAfterSequence: afterSequence,
      highWatermark: afterSequence,
      status: LayoutCollaborationReplayStatus.available,
      events: const [],
    ));
  }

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
