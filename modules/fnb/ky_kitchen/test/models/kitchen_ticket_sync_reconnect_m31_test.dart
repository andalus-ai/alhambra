import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:ky_kitchen/ky_kitchen.dart';

void main() {
  test('reconnect replays missed durable events from the saved checkpoint', () async {
    final stream = StreamController<KitchenTicketSyncEvent>.broadcast();
    final checkpoint = _Checkpoint(
      const KitchenTicketSyncCursor(trustedScopeId: 'scope-a', position: 4),
    );
    final replay = _Replay([
      _page(const [], 4),
      _page([_event(5)], 5),
    ], head: 4);
    final applied = <int>[];
    final session = KitchenTicketSyncSession(
      trustedScopeId: 'scope-a',
      syncPort: _Sync(stream.stream),
      replayPort: replay,
      checkpointPort: checkpoint,
      snapshotPort: _Snapshots(),
      applySnapshot: (_) async {},
      applyEvent: (event) async => applied.add(event.cursorPosition!),
    );

    final initial = await session.start();
    expect(initial.status, KitchenTicketSyncSessionStatus.live);
    expect(applied, isEmpty);
    expect(checkpoint.cursor.position, 4);

    // The transport is stopped while the durable journal continues to advance.
    await session.stop();
    final recovered = await session.reconnect();

    expect(recovered.status, KitchenTicketSyncSessionStatus.live);
    expect(applied, [5]);
    expect(checkpoint.cursor.position, 5);
    expect(replay.reads, 2);

    await session.dispose();
    await stream.close();
  });

  test('duplicate live notifications coalesce into idempotent journal replay', () async {
    final stream = StreamController<KitchenTicketSyncEvent>.broadcast();
    final checkpoint = _Checkpoint(
      const KitchenTicketSyncCursor(trustedScopeId: 'scope-a', position: 4),
    );
    final replay = _Replay([
      _page(const [], 4),
      _page([_event(5)], 5),
      _page(const [], 5),
    ], head: 4);
    final applied = <int>[];
    final session = KitchenTicketSyncSession(
      trustedScopeId: 'scope-a',
      syncPort: _Sync(stream.stream),
      replayPort: replay,
      checkpointPort: checkpoint,
      snapshotPort: _Snapshots(),
      applySnapshot: (_) async {},
      applyEvent: (event) async => applied.add(event.cursorPosition!),
    );

    await session.start();
    final wakeup = _event(5);
    stream
      ..add(wakeup)
      ..add(wakeup)
      ..add(wakeup);
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(applied, [5]);
    expect(checkpoint.cursor.position, 5);
    expect(session.status, KitchenTicketSyncSessionStatus.live);

    await session.dispose();
    await stream.close();
  });
}

KitchenTicketSyncEvent _event(int position) => KitchenTicketSyncEvent(
  eventId: 'event-$position',
  trustedScopeId: 'scope-a',
  ticket: KitchenTicket(
    id: 'ticket-$position',
    orderId: 'order-1',
    stationId: 'hot',
    stationName: 'Hot',
    customerLabel: 'Guest',
    dueAt: DateTime.utc(2026, 12, 15),
    stage: KitchenTicketStage.queued,
    items: const [],
  ),
  occurredAt: DateTime.utc(2026, 12, 15),
  cursorPosition: position,
);

KitchenTicketSyncReplayPage _page(
  List<KitchenTicketSyncEvent> events,
  int position,
) => KitchenTicketSyncReplayPage(
  events: events,
  nextCursor: KitchenTicketSyncCursor(
    trustedScopeId: 'scope-a',
    position: position,
  ),
  hasMore: false,
  cursorExpired: false,
);

class _Snapshots implements KitchenTicketSyncSnapshotPort {
  @override
  Future<KitchenTicketSyncSnapshot> loadSnapshot({
    required String trustedScopeId,
    String? stationId,
  }) async => KitchenTicketSyncSnapshot(
    tickets: const [],
    cursor: const KitchenTicketSyncCursor(
      trustedScopeId: 'scope-a',
      position: 4,
    ),
    capturedAt: DateTime.utc(2026, 12, 15),
  );
}

class _Sync implements KitchenTicketSyncPort {
  _Sync(this.events);
  final Stream<KitchenTicketSyncEvent> events;

  @override
  Stream<KitchenTicketSyncEvent> watchTickets({
    required String trustedScopeId,
    String? stationId,
  }) => events;
}

class _Replay implements KitchenTicketSyncReplayPort {
  _Replay(this.pages, {required this.head});
  final List<KitchenTicketSyncReplayPage> pages;
  int reads = 0;
  int head;

  @override
  Future<KitchenTicketSyncReplayPage> replayAfter({
    required String trustedScopeId,
    required KitchenTicketSyncCursor cursor,
    required int limit,
  }) async {
    final page = pages[reads++];
    if (!page.cursorExpired && page.nextCursor.position > head) {
      head = page.nextCursor.position;
    }
    return page;
  }

  @override
  Future<KitchenTicketSyncCursor> currentCursor({
    required String trustedScopeId,
  }) async => KitchenTicketSyncCursor(
    trustedScopeId: trustedScopeId,
    position: head,
  );
}

class _Checkpoint implements KitchenTicketSyncCheckpointPort {
  _Checkpoint(this.cursor);
  KitchenTicketSyncCursor? cursor;

  @override
  Future<KitchenTicketSyncCursor?> loadCheckpoint({
    required String trustedScopeId,
  }) async => cursor;

  @override
  Future<bool> advanceCheckpoint({
    required KitchenTicketSyncCursor expected,
    required KitchenTicketSyncCursor next,
  }) async {
    if (cursor != expected || next.trustedScopeId != expected.trustedScopeId ||
        next.position <= expected.position) {
      return false;
    }
    cursor = next;
    return true;
  }

  @override
  Future<void> replaceCheckpointAfterSnapshot({
    required String trustedScopeId,
    required KitchenTicketSyncCursor snapshotCursor,
  }) async {
    if (trustedScopeId != snapshotCursor.trustedScopeId) {
      throw StateError('Snapshot scope mismatch.');
    }
    cursor = snapshotCursor;
  }
}
