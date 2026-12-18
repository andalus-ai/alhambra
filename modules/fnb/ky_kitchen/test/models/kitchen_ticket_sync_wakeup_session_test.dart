import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:ky_kitchen/ky_kitchen.dart';

void main() {
  test('wake-up-only transport triggers authoritative journal replay', () async {
    final notifications = StreamController<KitchenTicketSyncWakeup>.broadcast();
    final checkpoint = _Checkpoint();
    final replay = _Replay();
    final applied = Completer<int>();
    final session = KitchenTicketSyncSession(
      trustedScopeId: 'tenant-a',
      wakeupPort: _Wakeups(notifications.stream),
      replayPort: replay,
      checkpointPort: checkpoint,
      snapshotPort: _Snapshots(),
      applySnapshot: (_) async {},
      applyEvent: (event) async => applied.complete(event.cursorPosition!),
    );

    final started = await session.start();
    expect(started.status, KitchenTicketSyncSessionStatus.live);
    replay.head = 1;
    replay.page = _page([_event(1)], 1);
    notifications.add(KitchenTicketSyncWakeup(
      trustedScopeId: 'tenant-a',
      transportEventId: 'sse-1',
    ));

    expect(await applied.future.timeout(const Duration(seconds: 1)), 1);
    expect(checkpoint.cursor.position, 1);
    await session.dispose();
    await notifications.close();
  });

  test('session requires at least one notification transport', () {
    expect(
      () => KitchenTicketSyncSession(
        trustedScopeId: 'tenant-a',
        replayPort: _Replay(),
        checkpointPort: _Checkpoint(),
        snapshotPort: _Snapshots(),
        applySnapshot: (_) async {},
        applyEvent: (_) async {},
      ),
      throwsArgumentError,
    );
  });
}

class _Wakeups implements KitchenTicketSyncWakeupPort {
  _Wakeups(this.stream);
  final Stream<KitchenTicketSyncWakeup> stream;
  @override
  Stream<KitchenTicketSyncWakeup> watchWakeups({required String trustedScopeId}) => stream;
}

class _Snapshots implements KitchenTicketSyncSnapshotPort {
  @override
  Future<KitchenTicketSyncSnapshot> loadSnapshot({required String trustedScopeId, String? stationId}) async =>
      KitchenTicketSyncSnapshot(
        tickets: const [],
        cursor: KitchenTicketSyncCursor(trustedScopeId: trustedScopeId, position: 0),
        capturedAt: DateTime.utc(2026, 12, 15),
      );
}

class _Checkpoint implements KitchenTicketSyncCheckpointPort {
  KitchenTicketSyncCursor? cursor = const KitchenTicketSyncCursor(trustedScopeId: 'tenant-a', position: 0);
  @override
  Future<KitchenTicketSyncCursor?> loadCheckpoint({required String trustedScopeId}) async => cursor;
  @override
  Future<bool> advanceCheckpoint({required KitchenTicketSyncCursor expected, required KitchenTicketSyncCursor next}) async {
    if (cursor != expected) return false;
    cursor = next;
    return true;
  }
  @override
  Future<void> replaceCheckpointAfterSnapshot({required String trustedScopeId, required KitchenTicketSyncCursor snapshotCursor}) async {
    cursor = snapshotCursor;
  }
}

class _Replay implements KitchenTicketSyncReplayPort {
  int head = 0;
  KitchenTicketSyncReplayPage page = _page(const [], 0);
  bool served = false;
  @override
  Future<KitchenTicketSyncReplayPage> replayAfter({required String trustedScopeId, required KitchenTicketSyncCursor cursor, required int limit}) async {
    if (!served && page.events.isNotEmpty) {
      served = true;
      return page;
    }
    return _page(const [], cursor.position);
  }
  @override
  Future<KitchenTicketSyncCursor> currentCursor({required String trustedScopeId}) async =>
      KitchenTicketSyncCursor(trustedScopeId: trustedScopeId, position: head);
}

KitchenTicketSyncEvent _event(int position) => KitchenTicketSyncEvent(
  eventId: 'event-$position',
  trustedScopeId: 'tenant-a',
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

KitchenTicketSyncReplayPage _page(List<KitchenTicketSyncEvent> events, int position) =>
    KitchenTicketSyncReplayPage(
      events: events,
      nextCursor: KitchenTicketSyncCursor(trustedScopeId: 'tenant-a', position: position),
      hasMore: false,
      cursorExpired: false,
    );
