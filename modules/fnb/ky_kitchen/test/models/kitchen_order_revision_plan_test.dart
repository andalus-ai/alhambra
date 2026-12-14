import 'package:flutter_test/flutter_test.dart';
import 'package:ky_kitchen/ky_kitchen.dart';

void main() {
  test('creates tickets for stations not yet persisted', () {
    final batch = _batch();
    final plan = KitchenOrderRevisionPlan.create(
      batch: batch,
      existingTickets: const [],
    );

    expect(plan.decisions, hasLength(2));
    expect(
      plan.decisions.every((decision) =>
          decision.disposition == KitchenOrderRevisionDisposition.create),
      isTrue,
    );
    expect(plan.canApplyAutomatically, isTrue);
  });

  test('allows queued tickets to be replaced by a newer revision', () {
    final batch = _batch(revision: 2);
    final plan = KitchenOrderRevisionPlan.create(
      batch: batch,
      existingTickets: [_existing(revision: 1, stage: KitchenTicketStage.queued)],
    );

    expect(
      plan.decisions.first.disposition,
      KitchenOrderRevisionDisposition.replaceQueued,
    );
    expect(plan.canApplyAutomatically, isTrue);
  });

  for (final stage in [
    KitchenTicketStage.firing,
    KitchenTicketStage.plating,
    KitchenTicketStage.ready,
  ]) {
    test('requires review before changing a ticket in $stage', () {
      final plan = KitchenOrderRevisionPlan.create(
        batch: _batch(revision: 2),
        existingTickets: [_existing(revision: 1, stage: stage)],
      );

      expect(
        plan.decisions.first.disposition,
        KitchenOrderRevisionDisposition.reviewInProgress,
      );
      expect(plan.requiresOperatorReview, isTrue);
      expect(plan.canApplyAutomatically, isFalse);
    });
  }

  for (final stage in [
    KitchenTicketStage.served,
    KitchenTicketStage.cancelled,
  ]) {
    test('does not reopen a $stage ticket implicitly', () {
      final plan = KitchenOrderRevisionPlan.create(
        batch: _batch(revision: 2),
        existingTickets: [_existing(revision: 1, stage: stage)],
      );

      expect(
        plan.decisions.first.disposition,
        KitchenOrderRevisionDisposition.reviewClosed,
      );
      expect(plan.canApplyAutomatically, isFalse);
    });
  }

  test('rejects an older order revision', () {
    final plan = KitchenOrderRevisionPlan.create(
      batch: _batch(revision: 1),
      existingTickets: [_existing(revision: 2, stage: KitchenTicketStage.queued)],
    );

    expect(plan.hasStaleRevision, isTrue);
    expect(
      plan.decisions.first.disposition,
      KitchenOrderRevisionDisposition.rejectStale,
    );
  });

  test('treats equal revision as replay candidate, not payload proof', () {
    final plan = KitchenOrderRevisionPlan.create(
      batch: _batch(revision: 2),
      existingTickets: [_existing(revision: 2, stage: KitchenTicketStage.firing)],
    );

    expect(
      plan.decisions.first.disposition,
      KitchenOrderRevisionDisposition.sameRevisionReplay,
    );
    expect(plan.requiresPayloadVerification, isTrue);
    expect(plan.canApplyAutomatically, isFalse);
  });

  test('preserves legacy tickets without a source revision for review', () {
    final legacy = _existing(
      revision: null,
      stage: KitchenTicketStage.queued,
    );
    final plan = KitchenOrderRevisionPlan.create(
      batch: _batch(revision: 2),
      existingTickets: [legacy],
    );

    expect(
      plan.decisions.first.disposition,
      KitchenOrderRevisionDisposition.reviewLegacy,
    );
  });

  test('does not infer cancellation when a station disappears', () {
    final existing = [
      _existing(
        id: 'kitchen:order-42:grill',
        stationId: 'grill',
        revision: 1,
        stage: KitchenTicketStage.queued,
      ),
    ];
    final plan = KitchenOrderRevisionPlan.create(
      batch: _batch(revision: 2, stations: ['bar']),
      existingTickets: existing,
    );

    expect(plan.decisions.single.disposition, KitchenOrderRevisionDisposition.create);
    expect(plan.untouchedExistingTickets, existing);
  });
}

KitchenOrderDispatchBatch _batch({
  int revision = 2,
  List<String> stations = const ['grill', 'bar'],
}) {
  return KitchenOrderDispatchBatch.fromAcceptedOrder(
    AcceptedCommerceOrderSnapshot(
      orderId: 'order-42',
      revision: revision,
      customerLabel: 'Table 4',
      dueAt: DateTime(2026, 12, 13, 12),
      lines: [
        for (final station in stations)
          KitchenOrderLineSnapshot(
            id: 'line-$station',
            productId: 'product-$station',
            menuItemId: 'menu-$station',
            name: 'Item $station',
            quantity: 1,
            stationId: station,
            stationName: station,
          ),
      ],
    ),
  );
}

KitchenTicket _existing({
  String id = 'kitchen:order-42:grill',
  String stationId = 'grill',
  int? revision = 1,
  required KitchenTicketStage stage,
}) {
  return KitchenTicket(
    id: id,
    orderId: 'order-42',
    sourceOrderRevision: revision,
    stationId: stationId,
    stationName: stationId,
    customerLabel: 'Table 4',
    dueAt: DateTime(2026, 12, 13, 12),
    stage: stage,
    items: const [
      KitchenTicketItem(menuItemId: 'menu-grill', name: 'Grill', quantity: 1),
    ],
  );
}
