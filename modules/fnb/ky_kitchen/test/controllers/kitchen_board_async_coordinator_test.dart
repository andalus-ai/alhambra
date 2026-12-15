import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:ky_kitchen/ky_kitchen.dart';

void main() {
  test('discards an older refresh response after a newer request completes', () async {
    final first = Completer<List<KitchenTicket>>();
    final second = Completer<List<KitchenTicket>>();
    var call = 0;
    final query = _FakeQueryPort((_, __) {
      call++;
      return call == 1 ? first.future : second.future;
    });
    final controller = _controller();
    final coordinator = _coordinator(controller, query);

    final oldRefresh = coordinator.refresh();
    final latestRefresh = coordinator.refresh();
    second.complete([_ticket(id: 'latest')]);

    expect(await latestRefresh, isTrue);
    first.complete([_ticket(id: 'stale')]);

    expect(await oldRefresh, isFalse);
    expect(controller.queue.tickets.map((ticket) => ticket.id), ['latest']);
    expect(coordinator.status, KitchenBoardLoadStatus.loaded);
    coordinator.dispose();
    controller.dispose();
  });

  test('durable action uses current ticket version and refreshes persisted data', () async {
    final queued = _ticket();
    final firing = queued.copyWith(
      stage: KitchenTicketStage.firing,
      stateVersion: 1,
    );
    var reads = 0;
    final query = _FakeQueryPort((_, __) async {
      reads++;
      return [reads == 1 ? queued : firing];
    });
    KitchenTicketTransitionCommand? received;
    final transition = _FakeTransitionPort((scope, command) async {
      expect(scope, 'tenant-a/workspace-1');
      received = command;
      return KitchenTicketTransitionResult(
        outcome: KitchenTicketTransitionOutcome.applied,
        commandId: command.commandId,
        ticketId: command.ticketId,
        ticket: firing,
      );
    });
    final controller = _controller();
    final coordinator = _coordinator(
      controller,
      query,
      transitionPort: transition,
    );

    expect(await coordinator.refresh(), isTrue);
    final result = await coordinator.applyAction(
      ticketId: 'ticket-1',
      action: KitchenTicketAction.startFiring,
    );

    expect(result?.applied, isTrue);
    expect(received?.expectedStage, KitchenTicketStage.queued);
    expect(received?.expectedStateVersion, 0);
    expect(received?.operator.id, 'staff-1');
    expect(controller.queue.tickets.single.stage, KitchenTicketStage.firing);
    expect(controller.queue.tickets.single.stateVersion, 1);
    expect(coordinator.lastTransitionResult?.applied, isTrue);
    expect(coordinator.actionInProgress, isFalse);
    coordinator.dispose();
    controller.dispose();
  });
}

KitchenBoardController _controller() {
  return KitchenBoardController(
    stations: const <FnbKitchenStation>[],
    queue: KitchenTicketQueue(tickets: const [], now: DateTime.utc(2026, 12, 15)),
  );
}

KitchenBoardAsyncCoordinator _coordinator(
  KitchenBoardController controller,
  KitchenTicketQueryPort query, {
  KitchenTicketTransitionPort? transitionPort,
}) {
  return KitchenBoardAsyncCoordinator(
    controller: controller,
    queryPort: query,
    transitionPort: transitionPort ?? _FakeTransitionPort((_, command) async {
      return KitchenTicketTransitionResult(
        outcome: KitchenTicketTransitionOutcome.applied,
        commandId: command.commandId,
        ticketId: command.ticketId,
      );
    }),
    trustedScopeId: 'tenant-a/workspace-1',
    commandFactory: (ticket, action) => KitchenTicketTransitionCommand(
      commandId: 'command-1',
      ticketId: ticket.id,
      action: action,
      expectedStage: ticket.stage,
      expectedStateVersion: ticket.stateVersion,
      operator: const KitchenOperatorContext(
        id: 'staff-1',
        displayName: 'Operator',
      ),
      occurredAt: DateTime.utc(2026, 12, 15),
    ),
  );
}

KitchenTicket _ticket({String id = 'ticket-1'}) {
  return KitchenTicket(
    id: id,
    orderId: 'order-1',
    stationId: 'hot',
    stationName: 'Hot',
    customerLabel: 'Guest',
    dueAt: DateTime.utc(2026, 12, 15, 12),
    stage: KitchenTicketStage.queued,
    items: const [],
  );
}

class _FakeQueryPort implements KitchenTicketQueryPort {
  _FakeQueryPort(this.onList);

  final Future<List<KitchenTicket>> Function(String? stationId, int call) onList;
  int calls = 0;

  @override
  Future<List<KitchenTicket>> listTickets({
    required String trustedScopeId,
    String? orderId,
    String? stationId,
  }) {
    expect(trustedScopeId, 'tenant-a/workspace-1');
    calls++;
    return onList(stationId, calls);
  }
}

class _FakeTransitionPort implements KitchenTicketTransitionPort {
  _FakeTransitionPort(this.onTransition);

  final Future<KitchenTicketTransitionResult> Function(
    String scope,
    KitchenTicketTransitionCommand command,
  ) onTransition;

  @override
  Future<KitchenTicketTransitionResult> transitionTicket({
    required String trustedScopeId,
    required KitchenTicketTransitionCommand command,
  }) => onTransition(trustedScopeId, command);

  @override
  Future<List<KitchenTicketActionAuditRecord>> listTicketActionHistory({
    required String trustedScopeId,
    required String ticketId,
  }) async => const [];
}
