import 'dart:async';

import 'package:alhambra_layout_collaboration/layout_collaboration.dart';
import 'package:test/test.dart';

void main() {
  final now = DateTime.utc(2026, 12, 18, 8);
  final asset = LayoutMetadataAssetReference(assetId: 'floor', version: 2);
  final presence = LayoutEditorPresence(
    participantId: 'person',
    sessionId: 'session',
    displayName: 'Editor',
    lastSeenAt: now,
  );

  late _FakeGateway gateway;
  late LayoutCollaborationSession session;

  setUp(() {
    gateway = _FakeGateway();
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

  test('connect subscribes and loads the correct document snapshot', () async {
    final snapshot = await session.connect(documentId: 'doc', initialPresence: presence);
    expect(session.state, LayoutCollaborationConnectionState.connected);
    expect(snapshot.documentId, 'doc');
    expect(gateway.publishedPresence, 1);
  });

  test('rejects overlapping acquisition and releases a late lease after close', () async {
    await session.connect(documentId: 'doc', initialPresence: presence);
    final completer = Completer<LayoutEditLease?>();
    gateway.pendingAcquire = completer;
    final pending = session.acquireLease(
      asset: asset,
      requestedTtl: const Duration(minutes: 1),
      nowUtc: now,
    );
    await expectLater(
      session.acquireLease(
        asset: asset,
        requestedTtl: const Duration(minutes: 1),
        nowUtc: now,
      ),
      throwsStateError,
    );

    final closing = session.close();
    expect(session.state, LayoutCollaborationConnectionState.closed);
    completer.complete(gateway.makeLease(asset));
    await expectLater(pending, throwsStateError);
    await closing;
    expect(session.heldLeases, isEmpty);
    expect(gateway.releases, 1);
  });

  test('reconnect cannot supersede an initial connect still in progress', () async {
    final completer = Completer<void>();
    gateway.pendingPresencePublish = completer;
    final connecting = session.connect(
      documentId: 'doc',
      initialPresence: presence,
    );
    await expectLater(session.reconnect(nowUtc: now), throwsStateError);
    completer.complete();
    await connecting;
    expect(session.state, LayoutCollaborationConnectionState.connected);
  });

  test('close invalidates an in-flight connect without reopening the session', () async {
    final completer = Completer<void>();
    gateway.pendingPresencePublish = completer;
    final connecting = session.connect(
      documentId: 'doc',
      initialPresence: presence,
    );
    final closing = session.close();
    completer.complete();
    await expectLater(connecting, throwsStateError);
    await closing;
    expect(session.state, LayoutCollaborationConnectionState.closed);
  });

  test('close does not release a lease twice when release is already in flight', () async {
    await session.connect(documentId: 'doc', initialPresence: presence);
    await session.acquireLease(
      asset: asset,
      requestedTtl: const Duration(minutes: 1),
      nowUtc: now,
    );
    final completer = Completer<void>();
    gateway.pendingRelease = completer;
    final releasing = session.releaseLease(asset);
    final closing = session.close();
    completer.complete();
    await releasing;
    await closing;
    expect(gateway.releases, 1);
    expect(session.heldLeases, isEmpty);
  });

  test('invalid acquire request does not reserve the asset lease key', () async {
    await session.connect(documentId: 'doc', initialPresence: presence);
    await expectLater(
      session.acquireLease(
        asset: asset,
        requestedTtl: Duration.zero,
        nowUtc: now,
      ),
      throwsArgumentError,
    );
    final lease = await session.acquireLease(
      asset: asset,
      requestedTtl: const Duration(minutes: 1),
      nowUtc: now,
    );
    expect(lease.asset, asset);
  });

  test('rejects presence from a different participant session', () async {
    await session.connect(documentId: 'doc', initialPresence: presence);
    final other = LayoutEditorPresence(
      participantId: 'other',
      sessionId: 'session',
      displayName: 'Other',
      lastSeenAt: now,
    );
    await expectLater(session.publishPresence(other), throwsArgumentError);
  });

  test('acquires, renews and releases a fenced lease', () async {
    await session.connect(documentId: 'doc', initialPresence: presence);
    final lease = await session.acquireLease(
      asset: asset,
      requestedTtl: const Duration(minutes: 1),
      nowUtc: now,
    );
    expect(lease.fencingToken, 7);
    await expectLater(
      session.renewLease(
        asset: asset,
        requestedTtl: Duration.zero,
        nowUtc: now,
      ),
      throwsArgumentError,
    );
    final renewed = await session.renewLease(
      asset: asset,
      requestedTtl: const Duration(minutes: 1),
      nowUtc: now,
    );
    expect(renewed.fencingToken, 7);
    expect(renewed.expiresAt, now.add(const Duration(minutes: 2)));
    await session.releaseLease(asset);
    expect(session.heldLeases, isEmpty);
    expect(gateway.releases, 1);
  });

  test('rejects renewal that changes fencing token', () async {
    await session.connect(documentId: 'doc', initialPresence: presence);
    await session.acquireLease(
      asset: asset,
      requestedTtl: const Duration(minutes: 1),
      nowUtc: now,
    );
    gateway.renewWithNewToken = true;
    await expectLater(
      session.renewLease(
        asset: asset,
        requestedTtl: const Duration(minutes: 1),
        nowUtc: now,
      ),
      throwsStateError,
    );
    expect(session.heldLeases, isEmpty);
  });

  test('releases a late renewal result when close supersedes it', () async {
    await session.connect(documentId: 'doc', initialPresence: presence);
    await session.acquireLease(
      asset: asset,
      requestedTtl: const Duration(minutes: 1),
      nowUtc: now,
    );
    final completer = Completer<LayoutEditLease?>();
    gateway.pendingRenew = completer;
    final renewing = session.renewLease(
      asset: asset,
      requestedTtl: const Duration(minutes: 1),
      nowUtc: now,
    );
    final closing = session.close();
    completer.complete(gateway.makeLease(
      asset,
      ttl: const Duration(minutes: 2),
    ));
    await expectLater(renewing, throwsStateError);
    await closing;
    expect(session.heldLeases, isEmpty);
    expect(gateway.releases, 1);
  });

  test('reconnect drops a lease whose fencing token changed remotely', () async {
    await session.connect(documentId: 'doc', initialPresence: presence);
    await session.acquireLease(
      asset: asset,
      requestedTtl: const Duration(minutes: 1),
      nowUtc: now,
    );
    gateway.remoteToken = 8;
    await session.reconnect(nowUtc: now);
    expect(session.heldLeases, isEmpty);
    expect(session.state, LayoutCollaborationConnectionState.connected);
  });

  test('change notifications are deduplicated by change ID', () async {
    await session.connect(documentId: 'doc', initialPresence: presence);
    final event = LayoutCollaborationChange(
      changeId: 'event-1',
      kind: LayoutCollaborationChangeKind.versionPublished,
      previousAsset: asset,
      asset: LayoutMetadataAssetReference(assetId: 'floor', version: 3),
      actorParticipantId: 'someone',
      actorSessionId: 'another-session',
      occurredAt: now,
      sourceRevision: 5,
    );
    final received = <LayoutCollaborationChange>[];
    final subscription = session.changes.listen(received.add);
    gateway.events.add(event);
    gateway.events.add(event);
    await Future<void>.delayed(Duration.zero);
    expect(received, hasLength(1));
    await subscription.cancel();
  });


  test('sequence mode emits contiguous events and stops on a gap', () async {
    await session.connect(
      documentId: 'doc',
      initialPresence: presence,
      initialChangeSequence: 10,
    );
    final received = <LayoutCollaborationChange>[];
    final subscription = session.changes.listen(received.add);
    LayoutCollaborationChange event(int sequence) => LayoutCollaborationChange(
      changeId: 'event-$sequence',
      sequence: sequence,
      kind: LayoutCollaborationChangeKind.versionPublished,
      previousAsset: asset,
      asset: LayoutMetadataAssetReference(assetId: 'floor', version: 3),
      actorParticipantId: 'someone',
      actorSessionId: 'another-session',
      occurredAt: now,
      sourceRevision: 5,
    );
    gateway.events.add(event(11));
    gateway.events.add(event(13));
    gateway.events.add(event(12));
    await Future<void>.delayed(Duration.zero);
    expect(received.map((e) => e.sequence), [11]);
    expect(session.state, LayoutCollaborationConnectionState.reconnectRequired);
    await subscription.cancel();
  });

  test('sequence-mode reconnect requires a fresh authoritative checkpoint', () async {
    await session.connect(
      documentId: 'doc',
      initialPresence: presence,
      initialChangeSequence: 10,
    );
    await expectLater(
      session.reconnect(nowUtc: now),
      throwsArgumentError,
    );
    await session.reconnect(nowUtc: now, snapshotChangeSequence: 12);
    expect(session.state, LayoutCollaborationConnectionState.connected);
  });

  test('stream completion requires explicit reconnect', () async {
    await session.connect(documentId: 'doc', initialPresence: presence);
    await gateway.events.close();
    await Future<void>.delayed(Duration.zero);
    expect(session.state, LayoutCollaborationConnectionState.reconnectRequired);
    await session.reconnect(nowUtc: now);
    expect(session.state, LayoutCollaborationConnectionState.connected);
  });
}

final class _FakeGateway implements LayoutCollaborationGateway {
  final StreamController<LayoutCollaborationChange> events =
      StreamController<LayoutCollaborationChange>.broadcast();
  int publishedPresence = 0;
  int releases = 0;
  int remoteToken = 7;
  bool renewWithNewToken = false;
  Completer<LayoutEditLease?>? pendingAcquire;
  Completer<LayoutEditLease?>? pendingRenew;
  Completer<void>? pendingRelease;
  Completer<void>? pendingPresencePublish;
  LayoutEditLease? currentLease;

  @override
  Stream<LayoutCollaborationChange> watchChanges(String documentId) => events.stream;

  @override
  Future<LayoutPresenceSnapshot> loadPresence(String documentId) async =>
      LayoutPresenceSnapshot(
        documentId: documentId,
        capturedAt: DateTime.utc(2026, 12, 18, 8),
        participants: const [],
      );

  @override
  Future<void> publishPresence(String documentId, LayoutEditorPresence presence) async {
    publishedPresence++;
    await pendingPresencePublish?.future;
  }

  @override
  Future<LayoutEditLease?> acquireLease(LayoutEditLeaseRequest request) async {
    if (pendingAcquire != null) return pendingAcquire!.future;
    currentLease = makeLease(request.asset, ttl: request.requestedTtl);
    return currentLease;
  }

  LayoutEditLease makeLease(
    LayoutMetadataAssetReference asset, {
    Duration ttl = const Duration(minutes: 1),
  }) => LayoutEditLease(
    asset: asset,
    ownerParticipantId: 'person',
    ownerSessionId: 'session',
    fencingToken: remoteToken,
    expiresAt: DateTime.utc(2026, 12, 18, 8).add(ttl),
  );

  @override
  Future<LayoutEditLease?> renewLease(
    LayoutEditLease current, {
    required Duration requestedTtl,
  }) async {
    if (pendingRenew != null) return pendingRenew!.future;
    currentLease = LayoutEditLease(
      asset: current.asset,
      ownerParticipantId: current.ownerParticipantId,
      ownerSessionId: current.ownerSessionId,
      fencingToken: renewWithNewToken ? current.fencingToken + 1 : current.fencingToken,
      expiresAt: current.expiresAt.add(requestedTtl),
    );
    return currentLease;
  }

  @override
  Future<void> releaseLease(LayoutEditLease lease) async {
    releases++;
    await pendingRelease?.future;
    currentLease = null;
  }

  @override
  Future<LayoutEditLease?> readLease(LayoutMetadataAssetReference asset) async {
    final lease = currentLease;
    if (lease == null) return null;
    return LayoutEditLease(
      asset: lease.asset,
      ownerParticipantId: lease.ownerParticipantId,
      ownerSessionId: lease.ownerSessionId,
      fencingToken: remoteToken,
      expiresAt: lease.expiresAt,
    );
  }

  Future<void> dispose() async {
    if (!events.isClosed) await events.close();
  }
}
