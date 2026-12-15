import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:ky_kitchen/ky_kitchen.dart';

void main() {
  test('applies the next version and ignores duplicate or stale events', () async {
    final stream = StreamController<KitchenTicketSyncEvent>.broadcast();
    final initial = _ticket();
    final query = _QueryPort(() async => [initial]);
    final controller = _controller(initial);
    final sync = KitchenBoardSyncCoordinator(
      controller: controller,
      queryPort: query,
      syncPort: _SyncPort(stream.stream),
      trustedScopeId: 'scope-a',
    );

    expect(await sync.start(), isTrue);
    final updated = initial.copyWith(
      stage: KitchenTicketStage.firing,
      stateVersion: 1,
    );
    final event = _event('event-1', updated);
    stream.add(event);
    await Future<void>.delayed(Duration.zero);
    expect(controller.queue.tickets.single.stage, KitchenTicketStage.firing);

    stream.add(event);
    stream.add(_event('event-old', initial));
    await Future<void>.delayed(Duration.zero);
    expect(controller.queue.tickets.single.stateVersion, 1);

    await sync.stop();
    await stream.close();
    sync.dispose();
    controller.dispose();
  });

  test('buffers events during initial snapshot and replays after it', () async {
    final stream = StreamController<KitchenTicketSyncEvent>.broadcast();
    final initial = _ticket();
    final snapshotStarted = Completer<void>();
    final releaseSnapshot = Completer<List<KitchenTicket>>();
    final query = _QueryPort(() {
      if (!snapshotStarted.isCompleted) snapshotStarted.complete();
      return releaseSnapshot.future;
    });
    final controller = _controller(initial);
    final sync = KitchenBoardSyncCoordinator(
      controller: controller,
      queryPort: query,
      syncPort: _SyncPort(stream.stream),
      trustedScopeId: 'scope-a',
    );

    final starting = sync.start();
    await snapshotStarted.future;
    stream.add(_event(
      'during-snapshot',
      initial.copyWith(
        stage: KitchenTicketStage.firing,
        stateVersion: 1,
      ),
    ));
    releaseSnapshot.complete([initial]);
    expect(await starting, isTrue);
    expect(controller.queue.tickets.single.stage, KitchenTicketStage.firing);
    expect(controller.queue.tickets.single.stateVersion, 1);

    await sync.stop();
    await stream.close();
    sync.dispose();
    controller.dispose();
  });

  test('refreshes durable state on a version gap and rejects foreign scope', () async {
    final stream = StreamController<KitchenTicketSyncEvent>.broadcast();
    final initial = _ticket();
    final authoritative = initial.copyWith(
      stage: KitchenTicketStage.plating,
      stateVersion: 2,
    );
    var reads = 0;
    final query = _QueryPort(() async {
      reads++;
      return [reads == 1 ? initial : authoritative];
    });
    final controller = _controller(initial);
    final sync = KitchenBoardSyncCoordinator(
      controller: controller,
      queryPort: query,
      syncPort: _SyncPort(stream.stream),
      trustedScopeId: 'scope-a',
    );

    expect(await sync.start(), isTrue);
    stream.add(_event('foreign', authoritative, scope: 'scope-b'));
    stream.add(_event('gap', authoritative));
    await Future<void>.delayed(const Duration(milliseconds: 10));

    expect(reads, 2);
    expect(controller.queue.tickets.single.stage, KitchenTicketStage.plating);
    expect(controller.queue.tickets.single.stateVersion, 2);

    await sync.stop();
    await stream.close();
    sync.dispose();
    controller.dispose();
  });
}

KitchenBoardController _controller(KitchenTicket ticket) =>
    KitchenBoardController(
      stations: const <FnbKitchenStation>[],
      queue: KitchenTicketQueue(
        tickets: [ticket],
        now: DateTime.utc(2026, 12, 15),
      ),
    );

KitchenTicket _ticket() => KitchenTicket(
  id: 'ticket-1',
  orderId: 'order-1',
  stationId: 'hot',
  stationName: 'Hot',
  customerLabel: 'Guest',
  dueAt: DateTime.utc(2026, 12, 15, 12),
  stage: KitchenTicketStage.queued,
  items: const [],
);

KitchenTicketSyncEvent _event(
  String id,
  KitchenTicket ticket, {
  String scope = 'scope-a',
}) => KitchenTicketSyncEvent(
  eventId: id,
  trustedScopeId: scope,
  ticket: ticket,
  occurredAt: DateTime.utc(2026, 12, 15),
);

class _QueryPort implements KitchenTicketQueryPort {
  _QueryPort(this.onRead);
  final Future<List<KitchenTicket>> Function() onRead;

  @override
  Future<List<KitchenTicket>> listTickets({
    required String trustedScopeId,
    String? orderId,
    String? stationId,
  }) => onRead();
}

class _SyncPort implements KitchenTicketSyncPort {
  _SyncPort(this.events);
  final Stream<KitchenTicketSyncEvent> events;

  @override
  Stream<KitchenTicketSyncEvent> watchTickets({
    required String trustedScopeId,
    String? stationId,
  }) => events;
}
