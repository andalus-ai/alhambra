import 'package:flutter_test/flutter_test.dart';
import 'package:ky_kitchen/ky_kitchen.dart';

void main() {
  test(
    'ticket completes firing, plating, ready and verified handoff lifecycle',
    () {
      final now = DateTime(2026, 12, 26, 18, 30);
      final ticket = KitchenTicket(
        id: 'lifecycle-ticket',
        orderId: 'accepted-order-42',
        stationId: 'grill',
        stationName: 'Grill',
        customerLabel: 'Table 12',
        dueAt: now.add(const Duration(minutes: 12)),
        stage: KitchenTicketStage.queued,
        items: const [
          KitchenTicketItem(
            menuItemId: 'rendang',
            name: 'Short Rib Rendang',
            quantity: 2,
          ),
        ],
        serviceContext: const FnbServiceContext(
          notes: 'Confirm the requested garnish before handoff.',
        ),
      );
      final controller = KitchenBoardController(
        stations: const [
          FnbKitchenStation(
            id: 'grill',
            name: 'Grill',
            lead: 'Ayu',
            ticketsInProgress: 1,
            averageFireMinutes: 12,
            queueLabel: 'Active',
            status: FnbServiceStatus.busy,
          ),
        ],
        queue: KitchenTicketQueue(now: now, tickets: [ticket]),
        initialStationId: 'grill',
        initialTicketId: ticket.id,
      );
      addTearDown(controller.dispose);

      expect(controller.selectedTicket?.stage, KitchenTicketStage.queued);
      expect(controller.queue.activeTicketCount, 1);

      final transitions = [
        KitchenTicketAction.startFiring,
        KitchenTicketAction.moveToPlating,
        KitchenTicketAction.markReady,
      ];
      final expectedStages = [
        KitchenTicketStage.firing,
        KitchenTicketStage.plating,
        KitchenTicketStage.ready,
      ];

      for (var index = 0; index < transitions.length; index++) {
        final result = controller.applySelectedTicketActionResult(
          transitions[index],
        );

        expect(result.applied, isTrue, reason: transitions[index].label);
        expect(
          controller.selectedTicket?.stage,
          expectedStages[index],
          reason: transitions[index].label,
        );
        expect(
          controller.queue.tickets.single.stage,
          expectedStages[index],
        );
      }

      final readyTicket = controller.selectedTicket!;
      final handoffPlan = controller.handoffVerificationPlanFor(readyTicket);
      expect(handoffPlan.requiredStepCount, 1);
      expect(handoffPlan.steps.single.id, 'service-notes');
      expect(
        controller.canApplyTicketAction(
          ticket: readyTicket,
          action: KitchenTicketAction.serve,
        ),
        isFalse,
      );

      final blockedServe = controller.applySelectedTicketActionResult(
        KitchenTicketAction.serve,
      );
      expect(blockedServe.applied, isFalse);
      expect(blockedServe.outcome, KitchenTicketActionOutcome.unavailable);
      expect(controller.selectedTicket?.stage, KitchenTicketStage.ready);

      controller.setHandoffStepVerified(
        ticketId: ticket.id,
        stepId: 'service-notes',
        verified: true,
      );
      expect(
        controller
            .handoffVerificationPlanFor(controller.selectedTicket!)
            .isComplete,
        isTrue,
      );

      final served = controller.applySelectedTicketActionResult(
        KitchenTicketAction.serve,
      );
      expect(served.applied, isTrue);
      expect(served.updatedTicket?.stage, KitchenTicketStage.served);
      expect(controller.selectedTicketId, isNull);
      expect(controller.queue.activeTicketCount, 0);
      expect(
        controller.queue.tickets.single.stage,
        KitchenTicketStage.served,
      );
      expect(controller.handoffAuditEntries, hasLength(1));
      expect(controller.handoffAuditEntries.single.ticketId, ticket.id);
      expect(
        controller.handoffAuditEntries.single.summaryLabel,
        '1 check verified by Expo',
      );
      expect(
        controller.actionHistory.results
            .where((result) => result.applied)
            .map((result) => result.action),
        [
          KitchenTicketAction.serve,
          KitchenTicketAction.markReady,
          KitchenTicketAction.moveToPlating,
          KitchenTicketAction.startFiring,
        ],
      );
    },
  );
}
