import 'package:flutter_test/flutter_test.dart';
import 'package:ky_kitchen/ky_kitchen.dart';

void main() {
  late _TransactionPort transactions;
  late KitchenOrderDispatchAcceptanceService service;

  setUp(() {
    transactions = _TransactionPort();
    service = KitchenOrderDispatchAcceptanceService(
      transactions: transactions,
    );
  });

  test('maps accepted Commerce order and delegates atomic commit', () async {
    final result = await service.accept(
      acceptedOrder: _acceptedOrder(),
      trustedScopeId: 'tenant-a/workspace-main',
      payloadFingerprint: 'sha256:canonical-order-revision-4',
      occurredAt: DateTime(2026, 12, 13, 10, 30),
    );

    expect(result.outcome, KitchenDispatchCommitOutcome.committed);
    expect(transactions.calls, 1);
    expect(transactions.scopeId, 'tenant-a/workspace-main');
    expect(
      transactions.fingerprint,
      'sha256:canonical-order-revision-4',
    );
    expect(transactions.batch?.orderId, 'order-42');
    expect(transactions.batch?.orderRevision, 4);
    expect(transactions.batch?.tickets, hasLength(2));
    expect(transactions.occurredAt?.isUtc, isTrue);
  });

  test('preserves duplicate and idempotency-conflict outcomes', () async {
    transactions.outcome = KitchenDispatchCommitOutcome.duplicate;
    final duplicate = await service.accept(
      acceptedOrder: _acceptedOrder(),
      trustedScopeId: 'tenant-a',
      payloadFingerprint: 'fingerprint-v1',
      occurredAt: DateTime.utc(2026, 12, 13),
    );
    expect(duplicate.outcome, KitchenDispatchCommitOutcome.duplicate);

    transactions.outcome =
        KitchenDispatchCommitOutcome.idempotencyConflict;
    final conflict = await service.accept(
      acceptedOrder: _acceptedOrder(),
      trustedScopeId: 'tenant-a',
      payloadFingerprint: 'fingerprint-v2',
      occurredAt: DateTime.utc(2026, 12, 13),
    );
    expect(
      conflict.outcome,
      KitchenDispatchCommitOutcome.idempotencyConflict,
    );
  });

  test('rejects missing or untrimmed trusted scope before persistence', () {
    expect(
      () => service.accept(
        acceptedOrder: _acceptedOrder(),
        trustedScopeId: ' ',
        payloadFingerprint: 'fingerprint',
        occurredAt: DateTime.utc(2026, 12, 13),
      ),
      throwsArgumentError,
    );
    expect(transactions.calls, 0);
  });

  test('rejects missing canonical fingerprint before persistence', () {
    expect(
      () => service.accept(
        acceptedOrder: _acceptedOrder(),
        trustedScopeId: 'tenant-a',
        payloadFingerprint: '',
        occurredAt: DateTime.utc(2026, 12, 13),
      ),
      throwsArgumentError,
    );
    expect(transactions.calls, 0);
  });
}

AcceptedCommerceOrderSnapshot _acceptedOrder() {
  return AcceptedCommerceOrderSnapshot(
    orderId: 'order-42',
    revision: 4,
    customerLabel: 'Guest',
    dueAt: DateTime.utc(2026, 12, 13, 11),
    lines: [
      KitchenOrderLineSnapshot(
        id: 'line-1',
        productId: 'product-rice',
        menuItemId: 'menu-rice',
        name: 'Chicken rice',
        quantity: 2,
        stationId: 'hot',
        stationName: 'Hot kitchen',
        modifiers: const ['less spicy'],
        dietaryTags: const [FnbDietaryTag.halalFriendly],
        notes: 'No peanuts',
      ),
      KitchenOrderLineSnapshot(
        id: 'line-2',
        productId: 'product-drink',
        menuItemId: 'menu-drink',
        name: 'Iced tea',
        quantity: 1,
        stationId: 'bar',
        stationName: 'Beverage',
      ),
    ],
  );
}

class _TransactionPort implements KitchenOrderDispatchTransactionPort {
  int calls = 0;
  String? scopeId;
  String? fingerprint;
  KitchenOrderDispatchBatch? batch;
  DateTime? occurredAt;
  KitchenDispatchCommitOutcome outcome =
      KitchenDispatchCommitOutcome.committed;

  @override
  Future<KitchenDispatchCommitResult> commitAcceptedBatch({
    required String trustedScopeId,
    required String payloadFingerprint,
    required KitchenOrderDispatchBatch batch,
    required DateTime occurredAt,
  }) async {
    calls++;
    scopeId = trustedScopeId;
    fingerprint = payloadFingerprint;
    this.batch = batch;
    this.occurredAt = occurredAt;
    return KitchenDispatchCommitResult(
      outcome: outcome,
      ticketIds: batch.tickets.map((ticket) => ticket.id),
      outboxEventId: 'dispatch-event-1',
    );
  }
}
