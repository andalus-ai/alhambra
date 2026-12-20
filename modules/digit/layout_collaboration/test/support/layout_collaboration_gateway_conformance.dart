import 'dart:async';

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

  /// Complete only after the live subscription is registered at the host.
  ///
  /// This is a test synchronization barrier, not a production gateway API.
  Future<void> waitForLiveSubscription();

  /// Pause the next replay response after its event range and high-watermark
  /// have been sampled atomically, but before the future completes.
  Future<void> armReplayReadBarrier();

  /// Complete when the armed replay has sampled its consistent read boundary.
  Future<void> waitForReplayReadBarrier();

  /// Allow the paused replay response to complete.
  Future<void> releaseReplayReadBarrier();

  /// Complete after all live notifications for commits already completed by
  /// this fixture have been delivered to active local stream listeners.
  Future<void> flushLiveDelivery();

  /// Expire replay history through [sequence] inclusive.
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

    test('snapshot returns presence and the matching committed checkpoint',
        () async {
      const sessionId = 'conformance-session';
      await fixture.setPresence([
        LayoutEditorPresence(
          participantId: 'conformance-participant',
          sessionId: sessionId,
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
        [sessionId],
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
      await fixture.waitForLiveSubscription();
      final change = createChange('live-change');
      final assignedSequence = await fixture.commitChange(change);
      final event = await pendingEvent.timeout(const Duration(seconds: 5));

      expect(event.sequence, assignedSequence);
      expect(event.change.changeId, change.changeId);
    });

    test('replay/live handoff does not lose commits after replay watermark',
        () async {
      final initialSnapshot = await fixture.gateway.loadSequencedSnapshot(
        fixture.documentId,
      );
      final liveEvents = <LayoutCollaborationSequencedEvent>[];
      final subscription = fixture.gateway
          .watchSequencedChanges(fixture.documentId)
          .listen(liveEvents.add);
      try {
        await fixture.waitForLiveSubscription();

        final beforeWatermark = createChange('handoff-before-watermark');
        final beforeSequence = await fixture.commitChange(beforeWatermark);

        // The fixture pauses the response only after the host has sampled the
        // replay events and high-watermark from one consistent read boundary.
        await fixture.armReplayReadBarrier();
        final replayFuture = fixture.gateway.replaySequencedChanges(
          fixture.documentId,
          afterSequence: initialSnapshot.eventCheckpoint,
        );
        await fixture.waitForReplayReadBarrier();

        // These commits occur strictly after the replay watermark was sampled;
        // the already-active live subscription must carry them to the client.
        final afterChanges = [
          for (var index = 1; index <= eventCount; index++)
            createChange('handoff-after-watermark-$index'),
        ];
        final afterSequences = await Future.wait(
          afterChanges.map(fixture.commitChange),
        );

        await fixture.releaseReplayReadBarrier();
        final replay = await replayFuture;
        await fixture.flushLiveDelivery();

        expect(replay.isAvailable, isTrue);
        expect(
          replay.requestedAfterSequence,
          initialSnapshot.eventCheckpoint,
        );
        expect(replay.highWatermark, beforeSequence);
        expect(
          replay.events.map((event) => event.sequence),
          [beforeSequence],
        );
        expect(
          replay.events.single.change.changeId,
          beforeWatermark.changeId,
        );

        final expectedBySequence = <int, String>{
          beforeSequence: beforeWatermark.changeId,
          for (var index = 0; index < afterChanges.length; index++)
            afterSequences[index]: afterChanges[index].changeId,
        };
        final observedBySequence = <int, String>{};

        void record(LayoutCollaborationSequencedEvent event) {
          if (event.sequence <= initialSnapshot.eventCheckpoint) return;
          final previous = observedBySequence[event.sequence];
          expect(
            previous == null || previous == event.change.changeId,
            isTrue,
            reason: 'A sequence must never identify two different changes.',
          );
          observedBySequence[event.sequence] = event.change.changeId;
        }

        for (final event in replay.events) {
          record(event);
        }
        for (final event in liveEvents) {
          record(event);
        }

        final expectedSequences = expectedBySequence.keys.toList()..sort();
        final observedSequences = observedBySequence.keys.toList()..sort();
        expect(observedSequences, expectedSequences);
        for (final entry in expectedBySequence.entries) {
          expect(observedBySequence[entry.key], entry.value);
        }
      } finally {
        await subscription.cancel();
      }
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
