import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:ky_kitchen/ky_kitchen.dart';

void main() {
  test('initializes from atomic snapshot then replays later journal events', () async {
    final checkpoint = _Checkpoint(null);
    final replay = _Replay([_page([_event(6)], 6)]);
    final stream = StreamController<KitchenTicketSyncEvent>.broadcast();
    final snapshots = _Snapshots(const KitchenTicketSyncCursor(trustedScopeId: 'scope-a', position: 5));
    final applied = <int>[];
    final session = KitchenTicketSyncSession(
      trustedScopeId: 'scope-a', syncPort: _Sync(stream.stream),
      replayPort: replay, checkpointPort: checkpoint, snapshotPort: snapshots,
      applySnapshot: (_) async {},
      applyEvent: (event) async => applied.add(event.cursorPosition!),
    );
    final result = await session.start();
    expect(snapshots.calls, 1);
    expect(snapshots.stationIds, [null]);
    expect(applied, [6]);
    expect(checkpoint.cursor!.position, 6);
    expect(result.status, KitchenTicketSyncSessionStatus.live);
    expect(result.cursor.position, 6);
    await session.dispose();
    await stream.close();
  });

  test('expired checkpoint is replaced only after fresh snapshot is applied', () async {
    final checkpoint = _Checkpoint(const KitchenTicketSyncCursor(trustedScopeId: 'scope-a', position: 1));
    final replay = _Replay([
      KitchenTicketSyncReplayPage(
        events: const [], nextCursor: checkpoint.cursor!, hasMore: false, cursorExpired: true,
      ),
      _page([_event(9)], 9),
    ]);
    final stream = StreamController<KitchenTicketSyncEvent>.broadcast();
    final snapshots = _Snapshots(const KitchenTicketSyncCursor(trustedScopeId: 'scope-a', position: 8));
    var snapshotApplied = false;
    final session = KitchenTicketSyncSession(
      trustedScopeId: 'scope-a', syncPort: _Sync(stream.stream),
      replayPort: replay, checkpointPort: checkpoint, snapshotPort: snapshots,
      applySnapshot: (_) async => snapshotApplied = true,
      applyEvent: (_) async {},
    );
    final result = await session.start();
    expect(snapshotApplied, isTrue);
    expect(checkpoint.cursor.position, 9);
    expect(result.status, KitchenTicketSyncSessionStatus.live);
    expect(result.cursor.position, 9);
    await session.dispose();
    await stream.close();
  });

  test('live notifications trigger durable replay rather than direct event application', () async {
    final checkpoint = _Checkpoint(const KitchenTicketSyncCursor(trustedScopeId: 'scope-a', position: 4));
    final stream = StreamController<KitchenTicketSyncEvent>.broadcast();
    final replay = _Replay([_page(const [], 4), _page([_event(5)], 5)])..head = 4;
    final applied = <int>[];
    final session = KitchenTicketSyncSession(
      trustedScopeId: 'scope-a', syncPort: _Sync(stream.stream),
      replayPort: replay, checkpointPort: checkpoint,
      snapshotPort: _Snapshots(const KitchenTicketSyncCursor(trustedScopeId: 'scope-a', position: 4)),
      applySnapshot: (_) async {},
      applyEvent: (event) async => applied.add(event.cursorPosition!),
    );
    await session.start();
    stream.add(_event(5));
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(applied, [5]);
    expect(checkpoint.cursor.position, 5);
    await session.dispose();
    await stream.close();
  });
  test('station-filtered starts still synchronize the complete trusted scope', () async {
    final stream = StreamController<KitchenTicketSyncEvent>.broadcast();
    final sync = _Sync(stream.stream);
    final snapshots = _Snapshots(const KitchenTicketSyncCursor(trustedScopeId: 'scope-a', position: 3));
    final session = KitchenTicketSyncSession(
      trustedScopeId: 'scope-a', syncPort: sync,
      replayPort: _Replay([_page(const [], 3)]),
      checkpointPort: _Checkpoint(null),
      snapshotPort: snapshots,
      applySnapshot: (_) async {},
      applyEvent: (_) async {},
    );
    await session.start(stationId: 'hot');
    expect(sync.stationIds, [null]);
    expect(snapshots.stationIds, [null]);
    await session.dispose();
    await stream.close();
  });

  test('reconnect drains old session before opening a replacement subscription', () async {
    final stream = StreamController<KitchenTicketSyncEvent>.broadcast();
    final sync = _Sync(stream.stream);
    final session = KitchenTicketSyncSession(
      trustedScopeId: 'scope-a', syncPort: sync,
      replayPort: _Replay([_page(const [], 0), _page(const [], 0)]),
      checkpointPort: _Checkpoint(),
      snapshotPort: _Snapshots(const KitchenTicketSyncCursor(trustedScopeId: 'scope-a', position: 0)),
      applySnapshot: (_) async {},
      applyEvent: (_) async {},
    );
    await session.start();
    expect(sync.subscriptions, 1);
    final result = await session.reconnect();
    expect(sync.subscriptions, 2);
    expect(result.status, KitchenTicketSyncSessionStatus.live);
    expect(session.status, KitchenTicketSyncSessionStatus.live);
    await session.dispose();
    await stream.close();
  });

  test('transport errors expose disconnected health and concurrent reconnects share one recovery', () async {
    final stream = StreamController<KitchenTicketSyncEvent>.broadcast();
    final sync = _Sync(stream.stream);
    final session = KitchenTicketSyncSession(
      trustedScopeId: 'scope-a', syncPort: sync,
      replayPort: _Replay([_page(const [], 0), _page(const [], 0)]),
      checkpointPort: _Checkpoint(),
      snapshotPort: _Snapshots(const KitchenTicketSyncCursor(trustedScopeId: 'scope-a', position: 0)),
      applySnapshot: (_) async {},
      applyEvent: (_) async {},
    );
    await session.start();
    stream.addError(StateError('transport lost'));
    await Future<void>.delayed(Duration.zero);
    expect(session.status, KitchenTicketSyncSessionStatus.disconnected);
    expect(session.isTransportConnected, isFalse);

    final results = await Future.wait([
      session.reconnect(),
      session.reconnect(),
    ]);
    expect(results, hasLength(2));
    expect(sync.subscriptions, 2);
    expect(session.status, KitchenTicketSyncSessionStatus.live);
    expect(session.isTransportConnected, isTrue);
    await session.dispose();
    await stream.close();
  });

  test('reconnect does not report live when durable journal reconciliation fails', () async {
    final stream = StreamController<KitchenTicketSyncEvent>.broadcast();
    final replay = _Replay([_page(const [], 0), _page(const [], 0)]);
    final session = KitchenTicketSyncSession(
      trustedScopeId: 'scope-a', syncPort: _Sync(stream.stream),
      replayPort: replay,
      checkpointPort: _Checkpoint(),
      snapshotPort: _Snapshots(const KitchenTicketSyncCursor(trustedScopeId: 'scope-a', position: 0)),
      applySnapshot: (_) async {},
      applyEvent: (_) async {},
    );
    await session.start();
    replay.failure = StateError('journal unavailable');
    stream.addError(StateError('transport lost'));
    await Future<void>.delayed(Duration.zero);

    await expectLater(session.reconnect(), throwsStateError);
    expect(session.status, KitchenTicketSyncSessionStatus.failed);
    await session.dispose();
    await stream.close();
  });

  test('start stop and restart are serialized around an in-flight durable apply', () async {
    final stream = StreamController<KitchenTicketSyncEvent>.broadcast();
    final applyEntered = Completer<void>();
    final releaseApply = Completer<void>();
    var applyCount = 0;
    final sync = _Sync(stream.stream);
    final session = KitchenTicketSyncSession(
      trustedScopeId: 'scope-a', syncPort: sync,
      replayPort: _Replay([_page([_event(1)], 1), _page(const [], 1)]),
      checkpointPort: _Checkpoint(),
      snapshotPort: _Snapshots(const KitchenTicketSyncCursor(trustedScopeId: 'scope-a', position: 0)),
      applySnapshot: (_) async {},
      applyEvent: (_) async {
        applyCount++;
        applyEntered.complete();
        await releaseApply.future;
      },
    );

    final firstStart = session.start();
    await applyEntered.future;
    final stopped = session.stop();
    final restarted = session.start();
    expect(sync.subscriptions, 1);
    releaseApply.complete();

    await firstStart;
    await stopped;
    final result = await restarted;
    expect(sync.subscriptions, 2);
    expect(applyCount, 1);
    expect(result.status, KitchenTicketSyncSessionStatus.live);
    expect(session.status, KitchenTicketSyncSessionStatus.live);
    await session.dispose();
    await stream.close();
  });

  test('dispose immediately fences starts queued behind an active lifecycle operation', () async {
    final stream = StreamController<KitchenTicketSyncEvent>.broadcast();
    final applyEntered = Completer<void>();
    final releaseApply = Completer<void>();
    final session = KitchenTicketSyncSession(
      trustedScopeId: 'scope-a', syncPort: _Sync(stream.stream),
      replayPort: _Replay([_page([_event(1)], 1)]),
      checkpointPort: _Checkpoint(),
      snapshotPort: _Snapshots(const KitchenTicketSyncCursor(trustedScopeId: 'scope-a', position: 0)),
      applySnapshot: (_) async {},
      applyEvent: (_) async {
        applyEntered.complete();
        await releaseApply.future;
      },
    );

    final firstStart = session.start();
    await applyEntered.future;
    final disposed = session.dispose();
    final lateStart = session.start();
    releaseApply.complete();

    await firstStart;
    await disposed;
    await expectLater(lateStart, throwsStateError);
    expect(session.status, KitchenTicketSyncSessionStatus.stopped);
    await stream.close();
  });


  test('shared scope coordinator serializes snapshot recovery across sessions', () async {
    final streamA = StreamController<KitchenTicketSyncEvent>.broadcast();
    final streamB = StreamController<KitchenTicketSyncEvent>.broadcast();
    final checkpoint = _Checkpoint(null);
    final snapshots = _Snapshots(
      const KitchenTicketSyncCursor(trustedScopeId: 'scope-a', position: 0),
    );
    final coordinator = _SerialScopeCoordinator();
    final sessionA = KitchenTicketSyncSession(
      trustedScopeId: 'scope-a', syncPort: _Sync(streamA.stream),
      replayPort: _Replay([_page(const [], 0)]),
      checkpointPort: checkpoint, snapshotPort: snapshots,
      scopeCoordinator: coordinator,
      applySnapshot: (_) async {},
      applyEvent: (_) async {},
    );
    final sessionB = KitchenTicketSyncSession(
      trustedScopeId: 'scope-a', syncPort: _Sync(streamB.stream),
      replayPort: _Replay([_page(const [], 0)]),
      checkpointPort: checkpoint, snapshotPort: snapshots,
      scopeCoordinator: coordinator,
      applySnapshot: (_) async {},
      applyEvent: (_) async {},
    );

    await Future.wait([sessionA.start(), sessionB.start()]);
    expect(snapshots.calls, 1);
    expect(coordinator.maxConcurrent, 1);
    await Future.wait([sessionA.dispose(), sessionB.dispose()]);
    await streamA.close();
    await streamB.close();
  });

  test('dispose fences future starts and finishes in stopped state', () async {
    final stream = StreamController<KitchenTicketSyncEvent>.broadcast();
    final session = KitchenTicketSyncSession(
      trustedScopeId: 'scope-a', syncPort: _Sync(stream.stream),
      replayPort: _Replay([_page(const [], 0)]),
      checkpointPort: _Checkpoint(),
      snapshotPort: _Snapshots(const KitchenTicketSyncCursor(trustedScopeId: 'scope-a', position: 0)),
      applySnapshot: (_) async {},
      applyEvent: (_) async {},
    );
    await session.start();
    await session.dispose();
    expect(session.status, KitchenTicketSyncSessionStatus.stopped);
    await expectLater(session.start(), throwsStateError);
    await stream.close();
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

KitchenTicketSyncReplayPage _page(List<KitchenTicketSyncEvent> events, int position) =>
  KitchenTicketSyncReplayPage(
    events: events,
    nextCursor: KitchenTicketSyncCursor(trustedScopeId: 'scope-a', position: position),
    hasMore: false, cursorExpired: false,
  );

class _Snapshots implements KitchenTicketSyncSnapshotPort {
  _Snapshots(this.cursor);
  final KitchenTicketSyncCursor cursor;
  int calls = 0;
  final stationIds = <String?>[];
  @override
  Future<KitchenTicketSyncSnapshot> loadSnapshot({required String trustedScopeId, String? stationId}) async {
    calls++;
    stationIds.add(stationId);
    return KitchenTicketSyncSnapshot(tickets: const [], cursor: cursor, capturedAt: DateTime.utc(2026, 12, 15));
  }
}

class _Sync implements KitchenTicketSyncPort {
  _Sync(this.events);
  final Stream<KitchenTicketSyncEvent> events;
  int subscriptions = 0;
  final stationIds = <String?>[];
  @override
  Stream<KitchenTicketSyncEvent> watchTickets({required String trustedScopeId, String? stationId}) {
    subscriptions++;
    stationIds.add(stationId);
    return events;
  }
}

class _Replay implements KitchenTicketSyncReplayPort {
  _Replay(this.pages);
  final List<KitchenTicketSyncReplayPage> pages;
  int reads = 0;
  int head = 0;
  Object? failure;
  @override
  Future<KitchenTicketSyncReplayPage> replayAfter({required String trustedScopeId, required KitchenTicketSyncCursor cursor, required int limit}) async {
    if (failure != null) throw failure!;
    final page = pages[reads++];
    if (!page.cursorExpired && page.nextCursor.position > head) head = page.nextCursor.position;
    return page;
  }
  @override
  Future<KitchenTicketSyncCursor> currentCursor({required String trustedScopeId}) async =>
    KitchenTicketSyncCursor(trustedScopeId: 'scope-a', position: head);
}

class _Checkpoint implements KitchenTicketSyncCheckpointPort {
  _Checkpoint([this.cursor = const KitchenTicketSyncCursor(trustedScopeId: 'scope-a', position: 0)]);
  KitchenTicketSyncCursor? cursor;
  @override
  Future<KitchenTicketSyncCursor?> loadCheckpoint({required String trustedScopeId}) async => cursor;
  @override
  Future<bool> advanceCheckpoint({required KitchenTicketSyncCursor expected, required KitchenTicketSyncCursor next}) async {
    if (cursor != expected || next.position <= expected.position) return false;
    cursor = next;
    return true;
  }
  @override
  Future<void> replaceCheckpointAfterSnapshot({required String trustedScopeId, required KitchenTicketSyncCursor snapshotCursor}) async {
    cursor = snapshotCursor;
  }
}

class _SerialScopeCoordinator implements KitchenTicketSyncScopeCoordinator {
  Future<void> _tail = Future<void>.value();
  int _active = 0;
  int maxConcurrent = 0;

  @override
  Future<T> runExclusive<T>({
    required String trustedScopeId,
    required Future<T> Function() action,
  }) {
    final result = _tail.then((_) async {
      _active++;
      if (_active > maxConcurrent) maxConcurrent = _active;
      try {
        return await action();
      } finally {
        _active--;
      }
    });
    _tail = result.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return result;
  }
}
