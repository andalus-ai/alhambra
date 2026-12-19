import 'package:test/test.dart';

import 'package:alhambra_layout_collaboration/layout_collaboration.dart';

/// Host-specific fixture required by the reusable gateway contract suite.
///
/// Implement this in the host adapter's own test package. [commitChange] must
/// execute the same durable write + event publication path used in production;
/// it must return the host-assigned sequence. Repeating a [changeId] must
/// return the original sequence without publishing a second logical event.
abstract interface class LayoutCollaborationGatewayConformanceFixture {
  LayoutReplayableCollaborationGateway get gateway;
  String get documentId;

  /// Reset the document, event log, replay retention and presence to an empty
  /// deterministic state before each test.
  Future<void> reset();

  /// Commit a change through the host's production application boundary.
  Future<int> commitChange(LayoutCollaborationChange change);

  /// Install deterministic presence through the host's normal presence path.
  Future<void> setPresence(Iterable<LayoutEditorPresence> participants);

  /// Expire replay history through [sequence] inclusive. Replay requests whose
  /// exclusive cursor is older than the retained window must be unavailable.
  Future<void> expireReplayThrough(int sequence);

  Future<void> dispose();
}

/// Defines reusable behavioral tests for a replay-capable host adapter.
///
/// This suite checks observable contract behavior. It cannot prove that a
/// database transaction is truly serializable or that tenant authorization is
/// correctly configured; each host must add storage/concurrency and
/// authorization tests against its real persistence and identity adapters.
void defineLayoutCollaborationGatewayConformance({
  required Future<LayoutCollaborationGatewayConformanceFixture> Function()
      createFixture,
  required LayoutCollaborationChange Function(String changeId) createChange,
  int eventCount = 3,
}) {
  if (eventCount < 2) {
    throw ArgumentError.value(eventCount, 'eventCount', 'Must be at least 2.');
  }

  group('Layout collaboration gateway conformance', () {
    late LayoutCollaborationGatewayConformanceFixture fixture;

    setUp(() async {
      fixture = await createFixture();
      await fixture.reset();
    });

    tearDown(() async {
      await fixture.dispose();
    });

    test('assigns contiguous monotonic sequences and stable retry identity',
        () async {
      final first = createChange('conformance-change-1');
      final firstSequence = await fixture.commitChange(first);
      final retriedSequence = await fixture.commitChange(first);
      expect(retriedSequence, firstSequence);

      final secondSequence = await fixture.commitChange(
        createChange('conformance-change-2'),
      );
      expect(firstSequence, greaterThan(0));
      expect(secondSequence, firstSequence + 1);
    });

    test('snapshot returns the checkpoint represented by committed state',
        () async {
      const participant = 'conformance-participant';
      const session = 'conformance-session';
      await fixture.setPresence([
        LayoutEditorPresence(
          participantId: participant,
          sessionId: session,
          displayName: 'Conformance editor',
          lastSeenAt: DateTime.utc(2026, 1, 1),
        ),
      ]);
      var lastSequence = 0;
      for (var index = 1; index <= eventCount; index++) {
        lastSequence = await fixture.commitChange(
          createChange('snapshot-change-$index'),
        );
      }

      final snapshot = await fixture.gateway.loadSequencedSnapshot(
        fixture.documentId,
      );
      expect(snapshot.presence.documentId, fixture.documentId);
      expect(
        snapshot.presence.participants.map((item) => item.sessionId),
        [session],
      );
      expect(snapshot.eventCheckpoint, lastSequence);
    });

    test('replay is complete, contiguous and exclusive of its cursor',
        () async {
      final sequences = <int>[];
      final expectedChangeIds = <String>[];
      for (var index = 1; index <= eventCount; index++) {
        final change = createChange('replay-change-$index');
        expectedChangeIds.add(change.changeId);
        sequences.add(await fixture.commitChange(change));
      }

      final replay = await fixture.gateway.replaySequencedChanges(
        fixture.documentId,
        afterSequence: sequences.first,
      );
      expect(replay.isAvailable, isTrue);
      expect(replay.requestedAfterSequence, sequences.first);
      expect(replay.highWatermark, sequences.last);
      expect(
        replay.events.map((event) => event.sequence).toList(),
        sequences.skip(1).toList(),
      );
      expect(
        replay.events.map((event) => event.change.changeId).toList(),
        expectedChangeIds.skip(1).toList(),
      );
    });

    test('live stream preserves the committed host sequence', () async {
      final pendingEvent = fixture.gateway
          .watchSequencedChanges(fixture.documentId)
          .first;
      final change = createChange('live-change');
      final assignedSequence = await fixture.commitChange(change);
      final event = await pendingEvent.timeout(const Duration(seconds: 5));

      expect(event.sequence, assignedSequence);
      expect(event.change.changeId, change.changeId);
    });

    test('expired replay is explicitly unavailable without partial events',
        () async {
      var lastSequence = 0;
      for (var index = 1; index <= eventCount; index++) {
        lastSequence = await fixture.commitChange(
          createChange('expired-change-$index'),
        );
      }
      await fixture.expireReplayThrough(lastSequence - 1);

      final replay = await fixture.gateway.replaySequencedChanges(
        fixture.documentId,
        afterSequence: 0,
      );
      expect(replay.isAvailable, isFalse);
      expect(replay.events, isEmpty);
      expect(replay.highWatermark, greaterThanOrEqualTo(lastSequence));
    });
  });
}
