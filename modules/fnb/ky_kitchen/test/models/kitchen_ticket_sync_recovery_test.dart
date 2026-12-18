import 'package:flutter_test/flutter_test.dart';
import 'package:ky_kitchen/ky_kitchen.dart';

void main() {
  test('replays in order and checkpoints after each successful application', () async {
    final checkpoint = _Checkpoint();
    final replay = _Replay([_page([_event(1), _event(2)], 2, more: true), _page([_event(3)], 3)]);
    final applied = <int>[];
    final result = await KitchenTicketSyncRecoveryRunner(
      replayPort: replay, checkpointPort: checkpoint,
    ).recover(
      trustedScopeId: 'scope-a', pageSize: 2,
      applyEvent: (event) async {
        applied.add(event.cursorPosition!);
        expect(checkpoint.cursor.position, event.cursorPosition! - 1);
      },
    );
    expect(applied, [1, 2, 3]);
    expect(checkpoint.cursor.position, 3);
    expect(result.status, KitchenTicketSyncRecoveryStatus.complete);
    expect(result.eventsApplied, 3);
    expect(result.pagesRead, 2);
  });

  test('expired cursor stops without advancing and snapshot can replace it', () async {
    final checkpoint = _Checkpoint(cursor: const KitchenTicketSyncCursor(trustedScopeId: 'scope-a', position: 2));
    final result = await KitchenTicketSyncRecoveryRunner(
      replayPort: _Replay([KitchenTicketSyncReplayPage(
        events: const [], nextCursor: checkpoint.cursor, hasMore: false, cursorExpired: true,
      )]), checkpointPort: checkpoint,
    ).recover(trustedScopeId: 'scope-a', applyEvent: (_) async {});
    expect(result.status, KitchenTicketSyncRecoveryStatus.cursorExpired);
    expect(checkpoint.cursor.position, 2);
    await checkpoint.replaceCheckpointAfterSnapshot(
      trustedScopeId: 'scope-a',
      snapshotCursor: const KitchenTicketSyncCursor(trustedScopeId: 'scope-a', position: 8),
    );
    expect(checkpoint.cursor.position, 8);
  });

  test('page budget is bounded and next run resumes from checkpoint', () async {
    final checkpoint = _Checkpoint();
    final runner = KitchenTicketSyncRecoveryRunner(
      replayPort: _Replay([_page([_event(1)], 1, more: true), _page([_event(2)], 2)]),
      checkpointPort: checkpoint,
    );
    final first = await runner.recover(trustedScopeId: 'scope-a', maxPages: 1, applyEvent: (_) async {});
    expect(first.status, KitchenTicketSyncRecoveryStatus.pageLimitReached);
    expect(first.nextCursor.position, 1);
    final second = await runner.recover(trustedScopeId: 'scope-a', applyEvent: (_) async {});
    expect(second.status, KitchenTicketSyncRecoveryStatus.complete);
    expect(second.nextCursor.position, 2);
  });

  test('failed apply leaves checkpoint unchanged', () async {
    final checkpoint = _Checkpoint();
    await expectLater(
      KitchenTicketSyncRecoveryRunner(
        replayPort: _Replay([_page([_event(1)], 1)]), checkpointPort: checkpoint,
      ).recover(trustedScopeId: 'scope-a', applyEvent: (_) async => throw StateError('failed')),
      throwsStateError,
    );
    expect(checkpoint.cursor.position, 0);
  });

  test('detects competing checkpoint writer', () async {
    final checkpoint = _Checkpoint()..rejectAdvance = true;
    final result = await KitchenTicketSyncRecoveryRunner(
      replayPort: _Replay([_page([_event(1)], 1)]), checkpointPort: checkpoint,
    ).recover(trustedScopeId: 'scope-a', applyEvent: (_) async {});
    expect(result.status, KitchenTicketSyncRecoveryStatus.checkpointConflict);
    expect(result.nextCursor.position, 0);
  });
}

KitchenTicketSyncEvent _event(int position) => KitchenTicketSyncEvent(
  eventId: 'event-$position', trustedScopeId: 'scope-a',
  ticket: KitchenTicket(
    id: 'ticket-$position', orderId: 'order-1', stationId: 'hot',
    stationName: 'Hot', customerLabel: 'Guest',
    dueAt: DateTime.utc(2026, 12, 15), stage: KitchenTicketStage.queued, items: const [],
  ),
  occurredAt: DateTime.utc(2026, 12, 15), cursorPosition: position,
);

KitchenTicketSyncReplayPage _page(List<KitchenTicketSyncEvent> events, int position, {bool more = false}) =>
  KitchenTicketSyncReplayPage(
    events: events,
    nextCursor: KitchenTicketSyncCursor(trustedScopeId: 'scope-a', position: position),
    hasMore: more, cursorExpired: false,
  );

class _Replay implements KitchenTicketSyncReplayPort {
  _Replay(this.pages);
  final List<KitchenTicketSyncReplayPage> pages;
  int reads = 0;
  @override
  Future<KitchenTicketSyncReplayPage> replayAfter({
    required String trustedScopeId, required KitchenTicketSyncCursor cursor, required int limit,
  }) async {
    expect(trustedScopeId, 'scope-a');
    expect(cursor.position, reads == 0 ? 0 : pages[reads - 1].nextCursor.position);
    return pages[reads++];
  }
  @override
  Future<KitchenTicketSyncCursor> currentCursor({required String trustedScopeId}) async =>
      const KitchenTicketSyncCursor(trustedScopeId: 'scope-a', position: 0);
}

class _Checkpoint implements KitchenTicketSyncCheckpointPort {
  _Checkpoint({this.cursor = const KitchenTicketSyncCursor(trustedScopeId: 'scope-a', position: 0)});
  KitchenTicketSyncCursor cursor;
  bool rejectAdvance = false;
  @override
  Future<KitchenTicketSyncCursor?> loadCheckpoint({required String trustedScopeId}) async => cursor;
  @override
  Future<bool> advanceCheckpoint({required KitchenTicketSyncCursor expected, required KitchenTicketSyncCursor next}) async {
    if (rejectAdvance || cursor != expected || next.trustedScopeId != expected.trustedScopeId || next.position <= expected.position) return false;
    cursor = next;
    return true;
  }
  @override
  Future<void> replaceCheckpointAfterSnapshot({required String trustedScopeId, required KitchenTicketSyncCursor snapshotCursor}) async {
    if (trustedScopeId != snapshotCursor.trustedScopeId || snapshotCursor.position < 0) throw ArgumentError('Snapshot cursor scope mismatch.');
    cursor = snapshotCursor;
  }
}
