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

  test('loads durable action history for the selected ticket', () async {
    final controller = _controller();
    final query = _FakeQueryPort((_, __) async => [_ticket()]);
    final audit = KitchenTicketActionAuditRecord(
      commandId: 'action-1',
      ticketId: 'ticket-1',
      orderId: 'order-1',
      action: KitchenTicketAction.startFiring,
      fromStage: KitchenTicketStage.queued,
      toStage: KitchenTicketStage.firing,
      stateVersion: 1,
      operator: const KitchenOperatorContext(id: 'staff-1', displayName: 'Operator'),
      occurredAt: DateTime.utc(2026, 12, 15, 10),
    );
    final transition = _FakeTransitionPort(
      (_, command) async => KitchenTicketTransitionResult(
        outcome: KitchenTicketTransitionOutcome.applied,
        commandId: command.commandId,
        ticketId: command.ticketId,
      ),
      onHistory: (scope, ticketId) async {
        expect(scope, 'tenant-a/workspace-1');
        expect(ticketId, 'ticket-1');
        return [audit];
      },
    );
    final coordinator = _coordinator(
      controller,
      query,
      transitionPort: transition,
    );

    await coordinator.refresh();
    expect(controller.selectedTicketId, 'ticket-1');
    expect(await coordinator.refreshActionHistory(ticketId: 'ticket-1'), isTrue);
    expect(coordinator.actionAuditHistory.single.commandId, 'action-1');
    expect(coordinator.historyLoading, isFalse);
    expect(coordinator.historyError, isNull);
    coordinator.dispose();
    controller.dispose();
  });

  test('discards audit history response after selected ticket changes', () async {
    final delayed = Completer<List<KitchenTicketActionAuditRecord>>();
    final controller = _controller();
    final query = _FakeQueryPort((_, __) async => [
      _ticket(),
      _ticket(id: 'ticket-2'),
    ]);
    final transition = _FakeTransitionPort(
      (_, command) async => KitchenTicketTransitionResult(
        outcome: KitchenTicketTransitionOutcome.applied,
        commandId: command.commandId,
        ticketId: command.ticketId,
      ),
      onHistory: (_, ticketId) => ticketId == 'ticket-1'
          ? delayed.future
          : Future.value([
              KitchenTicketActionAuditRecord(
                commandId: 'action-2',
                ticketId: 'ticket-2',
                orderId: 'order-1',
                action: KitchenTicketAction.startFiring,
                fromStage: KitchenTicketStage.queued,
                toStage: KitchenTicketStage.firing,
                stateVersion: 1,
                operator: const KitchenOperatorContext(id: 'staff-2', displayName: 'Second'),
                occurredAt: DateTime.utc(2026, 12, 15, 11),
              ),
            ]),
    );
    final coordinator = _coordinator(
      controller,
      query,
      transitionPort: transition,
    );

    await coordinator.refresh();
    final oldRead = coordinator.refreshActionHistory(ticketId: 'ticket-1');
    controller.selectTicket('ticket-2');
    final newRead = coordinator.refreshActionHistory(ticketId: 'ticket-2');
    expect(await newRead, isTrue);
    delayed.complete([
      KitchenTicketActionAuditRecord(
        commandId: 'action-1',
        ticketId: 'ticket-1',
        orderId: 'order-1',
        action: KitchenTicketAction.startFiring,
        fromStage: KitchenTicketStage.queued,
        toStage: KitchenTicketStage.firing,
        stateVersion: 1,
        operator: const KitchenOperatorContext(id: 'staff-1', displayName: 'First'),
        occurredAt: DateTime.utc(2026, 12, 15, 10),
      ),
    ]);
    expect(await oldRead, isFalse);
    expect(coordinator.actionAuditHistory.single.ticketId, 'ticket-2');
    coordinator.dispose();
    controller.dispose();
  });

  test(
    'durable actions run concurrently for different tickets but not the same ticket',
    () async {
      final queuedOne = _ticket(id: 'ticket-1');
      final queuedTwo = _ticket(id: 'ticket-2');
      final firingOne = queuedOne.copyWith(
        stage: KitchenTicketStage.firing,
        stateVersion: 1,
      );
      final firingTwo = queuedTwo.copyWith(
        stage: KitchenTicketStage.firing,
        stateVersion: 1,
      );
      var persisted = <KitchenTicket>[queuedOne, queuedTwo];
      final query = _FakeQueryPort((_, __) async => persisted);
      final firstTransition = Completer<KitchenTicketTransitionResult>();
      final secondTransition = Completer<KitchenTicketTransitionResult>();
      var transitionCalls = 0;
      final transition = _FakeTransitionPort((_, command) {
        transitionCalls++;
        return command.ticketId == 'ticket-1'
            ? firstTransition.future
            : secondTransition.future;
      });
      var commandSequence = 0;
      final controller = KitchenBoardController(
        stations: const <FnbKitchenStation>[],
        queue: KitchenTicketQueue(
          tickets: [queuedOne, queuedTwo],
          now: DateTime.utc(2026, 12, 15),
        ),
      );
      final coordinator = KitchenBoardAsyncCoordinator(
        controller: controller,
        queryPort: query,
        transitionPort: transition,
        trustedScopeId: 'tenant-a/workspace-1',
        commandFactory: (ticket, action) => KitchenTicketTransitionCommand(
          commandId: 'command-${++commandSequence}',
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
      addTearDown(coordinator.dispose);
      addTearDown(controller.dispose);

      final firstAction = coordinator.applyAction(
        ticketId: 'ticket-1',
        action: KitchenTicketAction.startFiring,
      );
      expect(coordinator.isActionInProgress('ticket-1'), isTrue);
      expect(coordinator.actionInProgress, isTrue);

      // A repeated intent for the same ticket is suppressed while its durable
      // command is pending, but another ticket remains independently usable.
      expect(
        await coordinator.applyAction(
          ticketId: 'ticket-1',
          action: KitchenTicketAction.startFiring,
        ),
        isNull,
      );
      final secondAction = coordinator.applyAction(
        ticketId: 'ticket-2',
        action: KitchenTicketAction.startFiring,
      );
      expect(coordinator.isActionInProgress('ticket-2'), isTrue);
      expect(transitionCalls, 2);

      persisted = [queuedOne, firingTwo];
      secondTransition.complete(
        const KitchenTicketTransitionResult(
          outcome: KitchenTicketTransitionOutcome.applied,
          commandId: 'command-2',
          ticketId: 'ticket-2',
          ticket: null,
        ),
      );
      expect((await secondAction)?.applied, isTrue);
      expect(coordinator.isActionInProgress('ticket-2'), isFalse);
      expect(coordinator.isActionInProgress('ticket-1'), isTrue);
      expect(coordinator.actionInProgress, isTrue);

      persisted = [firingOne, firingTwo];
      firstTransition.complete(
        const KitchenTicketTransitionResult(
          outcome: KitchenTicketTransitionOutcome.applied,
          commandId: 'command-1',
          ticketId: 'ticket-1',
          ticket: null,
        ),
      );
      expect((await firstAction)?.applied, isTrue);
      expect(coordinator.actionInProgress, isFalse);
      expect(controller.queue.tickets.map((ticket) => ticket.stage), [
        KitchenTicketStage.firing,
        KitchenTicketStage.firing,
      ]);
    },
  );

  test('maps stale and duplicate outcomes without retrying the old command', () async {
    final queued = _ticket();
    final refreshed = queued.copyWith(stateVersion: 1);
    var reads = 0;
    var commands = 0;
    final commandIds = <String>[];
    final query = _FakeQueryPort((_, __) async {
      reads++;
      return [reads == 1 ? queued : refreshed];
    });
    final transition = _FakeTransitionPort((_, command) async {
      commands++;
      commandIds.add(command.commandId);
      return KitchenTicketTransitionResult(
        outcome: commands == 1
            ? KitchenTicketTransitionOutcome.staleState
            : KitchenTicketTransitionOutcome.duplicate,
        commandId: command.commandId,
        ticketId: command.ticketId,
      );
    });
    final controller = _controller();
    final coordinator = _coordinator(
      controller,
      query,
      transitionPort: transition,
    );
    addTearDown(coordinator.dispose);
    addTearDown(controller.dispose);

    await coordinator.refresh();
    final stale = await coordinator.applyAction(
      ticketId: 'ticket-1',
      action: KitchenTicketAction.startFiring,
    );
    expect(stale?.outcome, KitchenTicketTransitionOutcome.staleState);
    expect(controller.queue.tickets.single.stateVersion, 1);
    expect(coordinator.lastTransitionFeedback?.kind,
        KitchenTicketTransitionFeedbackKind.stale);
    expect(coordinator.lastTransitionFeedback?.message, contains('changed'));
    expect(commands, 1);

    // A second operator intent is a new command; no automatic retry occurred.
    final duplicate = await coordinator.applyAction(
      ticketId: 'ticket-1',
      action: KitchenTicketAction.startFiring,
    );
    expect(duplicate?.outcome, KitchenTicketTransitionOutcome.duplicate);
    expect(coordinator.lastTransitionFeedback?.kind,
        KitchenTicketTransitionFeedbackKind.duplicate);
    expect(commands, 2);
    expect(commandIds.toSet(), hasLength(2));
  });

  test('surfaces uncertain unavailable outcome and never retries automatically', () async {
    final controller = _controller();
    final query = _FakeQueryPort((_, __) async => [_ticket()]);
    var commands = 0;
    final transition = _FakeTransitionPort((_, command) async {
      commands++;
      return KitchenTicketTransitionResult(
        outcome: KitchenTicketTransitionOutcome.unavailable,
        commandId: command.commandId,
        ticketId: command.ticketId,
      );
    });
    final coordinator = _coordinator(
      controller,
      query,
      transitionPort: transition,
    );
    addTearDown(coordinator.dispose);
    addTearDown(controller.dispose);

    await coordinator.refresh();
    final result = await coordinator.applyAction(
      ticketId: 'ticket-1',
      action: KitchenTicketAction.startFiring,
    );
    expect(result?.outcome, KitchenTicketTransitionOutcome.unavailable);
    expect(coordinator.lastTransitionFeedback?.isUncertain, isTrue);
    expect(coordinator.lastTransitionFeedback?.message, contains('Refresh'));
    expect(commands, 1);
  });

  test('accepted write remains distinct when reconciliation read fails', () async {
    var reads = 0;
    final query = _FakeQueryPort((_, __) async {
      reads++;
      if (reads == 2) throw StateError('read unavailable');
      return [_ticket()];
    });
    final controller = _controller();
    final coordinator = _coordinator(
      controller,
      query,
      transitionPort: _FakeTransitionPort((_, command) async {
        return KitchenTicketTransitionResult(
          outcome: KitchenTicketTransitionOutcome.applied,
          commandId: command.commandId,
          ticketId: command.ticketId,
        );
      }),
    );
    addTearDown(coordinator.dispose);
    addTearDown(controller.dispose);

    await coordinator.refresh();
    final result = await coordinator.applyAction(
      ticketId: 'ticket-1',
      action: KitchenTicketAction.startFiring,
    );
    expect(result?.outcome, KitchenTicketTransitionOutcome.applied);
    expect(coordinator.lastTransitionFeedback?.kind,
        KitchenTicketTransitionFeedbackKind.reconciliationFailed);
    expect(coordinator.lastTransitionFeedback?.isUncertain, isFalse);
    expect(coordinator.lastTransitionFeedback?.message, contains('accepted'));
    expect(coordinator.isActionInProgress('ticket-1'), isFalse);
    expect(coordinator.actionLifecycleFor('ticket-1'),
        KitchenTicketActionLifecycle.reconciliationRequired);
    expect(coordinator.ticketsRequiringReconciliation, contains('ticket-1'));
    expect(
      await coordinator.applyAction(
        ticketId: 'ticket-1',
        action: KitchenTicketAction.startFiring,
      ),
      isNull,
    );
    expect(coordinator.lastActionBlockReason, contains('Refresh the ticket'));

    expect(await coordinator.refresh(), isTrue);
    expect(coordinator.actionLifecycleFor('ticket-1'), isNull);
    expect(coordinator.ticketsRequiringReconciliation, isEmpty);
  });

  test('thrown transition error is reported as uncertain commit outcome', () async {
    final controller = _controller();
    final query = _FakeQueryPort((_, __) async => [_ticket()]);
    final coordinator = _coordinator(
      controller,
      query,
      transitionPort: _FakeTransitionPort((_, command) async {
        throw StateError('connection dropped after request');
      }),
    );
    addTearDown(coordinator.dispose);
    addTearDown(controller.dispose);

    await coordinator.refresh();
    await expectLater(
      coordinator.applyAction(
        ticketId: 'ticket-1',
        action: KitchenTicketAction.startFiring,
      ),
      throwsA(isA<StateError>()),
    );
    expect(coordinator.lastTransitionFeedback?.kind,
        KitchenTicketTransitionFeedbackKind.uncertain);
    expect(coordinator.lastTransitionFeedback?.message, contains('could not be confirmed'));
    expect(coordinator.isActionInProgress('ticket-1'), isFalse);
    expect(coordinator.actionLifecycleFor('ticket-1'),
        KitchenTicketActionLifecycle.reconciliationRequired);
    expect(coordinator.ticketsRequiringReconciliation, contains('ticket-1'));
    expect(await coordinator.refresh(), isTrue);
    expect(coordinator.actionLifecycleFor('ticket-1'), isNull);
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
  var commandSequence = 0;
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
      commandId: 'command-${++commandSequence}',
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
  _FakeTransitionPort(this.onTransition, {this.onHistory});

  final Future<KitchenTicketTransitionResult> Function(
    String scope,
    KitchenTicketTransitionCommand command,
  ) onTransition;
  final Future<List<KitchenTicketActionAuditRecord>> Function(
    String scope,
    String ticketId,
  )? onHistory;

  @override
  Future<KitchenTicketTransitionResult> transitionTicket({
    required String trustedScopeId,
    required KitchenTicketTransitionCommand command,
  }) => onTransition(trustedScopeId, command);

  @override
  Future<List<KitchenTicketActionAuditRecord>> listTicketActionHistory({
    required String trustedScopeId,
    required String ticketId,
  }) async {
    final handler = onHistory;
    if (handler == null) return const [];
    return handler(trustedScopeId, ticketId);
  }
}
