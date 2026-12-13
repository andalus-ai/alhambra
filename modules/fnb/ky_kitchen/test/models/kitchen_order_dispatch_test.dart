import 'package:flutter_test/flutter_test.dart';
import 'package:ky_fnb_core/ky_fnb_core.dart';
import 'package:ky_kitchen/ky_kitchen.dart';

void main() {
  test('groups accepted order lines by station and preserves line context', () {
    final order = _order();
    final batch = KitchenOrderDispatchBatch.fromAcceptedOrder(order);

    expect(batch.orderId, 'order-42');
    expect(batch.orderRevision, 7);
    expect(batch.idempotencyKey, 'commerce-order:order-42:7');
    expect(batch.tickets, hasLength(2));

    final grill = batch.tickets.firstWhere((ticket) => ticket.stationId == 'grill');
    expect(grill.id, 'kitchen:order-42:grill');
    expect(grill.stage, KitchenTicketStage.queued);
    expect(grill.sourceOrderRevision, 7);
    expect(grill.items, hasLength(2));
    expect(grill.items.first.sourceOrderLineId, 'line-1');
    expect(grill.items.first.sourceProductId, 'product-rendang');
    expect(grill.items.first.modifiers, ['no onion', 'extra sambal']);
    expect(grill.items.first.dietaryTags, [FnbDietaryTag.containsNuts]);
    expect(grill.items.first.notes, 'Separate sauce');
    expect(grill.items.last.sourceOrderLineId, 'line-2');
    expect(grill.serviceContext, isNull);
  });

  test('same accepted order revision produces stable retry identity', () {
    final first = KitchenOrderDispatchBatch.fromAcceptedOrder(_order());
    final retry = KitchenOrderDispatchBatch.fromAcceptedOrder(_order());

    expect(retry.idempotencyKey, first.idempotencyKey);
    expect(
      retry.tickets.map((ticket) => ticket.id),
      first.tickets.map((ticket) => ticket.id),
    );
  });

  test('new order revision changes dispatch idempotency key', () {
    final batch = KitchenOrderDispatchBatch.fromAcceptedOrder(
      _order(revision: 8),
    );

    expect(batch.idempotencyKey, 'commerce-order:order-42:8');
    expect(batch.tickets.singleWhere((ticket) => ticket.stationId == 'grill')
        .id, 'kitchen:order-42:grill');
  });

  test('rejects duplicate source line IDs', () {
    expect(
      () => AcceptedCommerceOrderSnapshot(
        orderId: 'order-42',
        revision: 1,
        customerLabel: 'Table 4',
        dueAt: DateTime(2026, 12, 13, 12),
        lines: [_line(id: 'same'), _line(id: 'same', stationId: 'bar')],
      ),
      throwsArgumentError,
    );
  });

  test('rejects empty orders and invalid quantities', () {
    expect(
      () => AcceptedCommerceOrderSnapshot(
        orderId: 'order-42',
        revision: 1,
        customerLabel: 'Table 4',
        dueAt: DateTime(2026, 12, 13, 12),
        lines: const [],
      ),
      throwsArgumentError,
    );
    expect(
      () => _line(quantity: 0),
      throwsArgumentError,
    );
  });

  test('rejects conflicting station labels', () {
    final order = AcceptedCommerceOrderSnapshot(
      orderId: 'order-42',
      revision: 1,
      customerLabel: 'Table 4',
      dueAt: DateTime(2026, 12, 13, 12),
      lines: [
        _line(id: 'line-1', stationId: 'grill', stationName: 'Grill'),
        _line(id: 'line-2', stationId: 'grill', stationName: 'Hot line'),
      ],
    );

    expect(
      () => KitchenOrderDispatchBatch.fromAcceptedOrder(order),
      throwsArgumentError,
    );
  });
}

AcceptedCommerceOrderSnapshot _order({int revision = 7}) {
  return AcceptedCommerceOrderSnapshot(
    orderId: 'order-42',
    revision: revision,
    customerLabel: 'Table 4',
    dueAt: DateTime(2026, 12, 13, 12),
    lines: [
      _line(
        id: 'line-1',
        productId: 'product-rendang',
        menuItemId: 'rendang',
        stationId: 'grill',
        stationName: 'Grill',
        modifiers: ['no onion', 'extra sambal'],
        dietaryTags: [FnbDietaryTag.containsNuts],
        notes: 'Separate sauce',
      ),
      _line(
        id: 'line-2',
        productId: 'product-soup',
        menuItemId: 'soup',
        stationId: 'grill',
        stationName: 'Grill',
      ),
      _line(
        id: 'line-3',
        productId: 'product-tea',
        menuItemId: 'tea',
        stationId: 'bar',
        stationName: 'Beverage',
      ),
    ],
  );
}

KitchenOrderLineSnapshot _line({
  String id = 'line-1',
  String productId = 'product-1',
  String menuItemId = 'menu-1',
  String stationId = 'grill',
  String stationName = 'Grill',
  int quantity = 1,
  List<String> modifiers = const [],
  List<FnbDietaryTag> dietaryTags = const [],
  String? notes,
}) {
  return KitchenOrderLineSnapshot(
    id: id,
    productId: productId,
    menuItemId: menuItemId,
    name: 'Menu item',
    quantity: quantity,
    stationId: stationId,
    stationName: stationName,
    modifiers: modifiers,
    dietaryTags: dietaryTags,
    notes: notes,
  );
}
