import 'package:flutter_test/flutter_test.dart';
import 'package:ky_fnb_production/ky_fnb_production.dart';

void main() {
  final now = DateTime.utc(2026, 12, 15, 10);
  FnbIngredientLot lot(String id, {double quantity = 5, DateTime? expiry, FnbIngredientLotStatus status = FnbIngredientLotStatus.released, String product = 'flour', String warehouse = 'w1', String unit = 'kg', DateTime? received}) =>
      FnbIngredientLot(id: id, productId: product, warehouseId: warehouse, lotCode: 'LOT-$id', unit: unit, availableQuantity: quantity, receivedAt: received ?? now.subtract(const Duration(days: 5)), expiryAt: expiry, status: status);

  test('allocates earliest expiry first and then receipt date', () {
    final plan = FnbLotAllocationPlan.fefo(productId: 'flour', warehouseId: 'w1', requestedQuantity: 6, unit: 'kg', asOf: now, lots: [
      lot('later', expiry: now.add(const Duration(days: 20))),
      lot('earlier', expiry: now.add(const Duration(days: 2))),
      lot('no-expiry'),
    ]);
    expect(plan.allocations.map((a) => a.lotId), ['earlier', 'later']);
    expect(plan.allocations.map((a) => a.quantity), [5, 1]);
  });

  test('excludes expired, quarantined, recalled and depleted lots', () {
    final plan = FnbLotAllocationPlan.fefo(productId: 'flour', warehouseId: 'w1', requestedQuantity: 2, unit: 'kg', asOf: now, lots: [
      lot('expired', expiry: now),
      lot('quarantine', status: FnbIngredientLotStatus.quarantined),
      lot('recalled', status: FnbIngredientLotStatus.recalled),
      lot('depleted', quantity: 0),
      lot('good', quantity: 2),
    ]);
    expect(plan.allocations.single.lotId, 'good');
  });

  test('does not mix products, warehouses or units', () {
    final plan = FnbLotAllocationPlan.fefo(productId: 'flour', warehouseId: 'w1', requestedQuantity: 1, unit: 'kg', asOf: now, lots: [
      lot('other-product', product: 'sugar'), lot('other-warehouse', warehouse: 'w2'), lot('other-unit', unit: 'g'), lot('match'),
    ]);
    expect(plan.allocations.single.lotId, 'match');
  });

  test('fails closed when eligible stock is insufficient', () {
    expect(() => FnbLotAllocationPlan.fefo(productId: 'flour', warehouseId: 'w1', requestedQuantity: 6, unit: 'kg', asOf: now, lots: [lot('short', quantity: 5)]), throwsStateError);
  });

  test('rejects duplicate lot IDs and invalid quantities', () {
    expect(() => FnbLotAllocationPlan.fefo(productId: 'flour', warehouseId: 'w1', requestedQuantity: 1, unit: 'kg', asOf: now, lots: [lot('same'), lot('same')]), throwsArgumentError);
    expect(() => FnbLotAllocationPlan.fefo(productId: 'flour', warehouseId: 'w1', requestedQuantity: double.infinity, unit: 'kg', asOf: now, lots: [lot('a')]), throwsArgumentError);
  });

  test('expiry-less lots are considered after dated lots', () {
    final plan = FnbLotAllocationPlan.fefo(productId: 'flour', warehouseId: 'w1', requestedQuantity: 6, unit: 'kg', asOf: now, lots: [
      lot('no-expiry'), lot('dated', expiry: now.add(const Duration(days: 3))),
    ]);
    expect(plan.allocations.map((a) => a.lotId), ['dated', 'no-expiry']);
  });
}