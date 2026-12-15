import 'package:alhambra_supply_chain_inventory_domain/alhambra_supply_chain_inventory_domain.dart';
import 'package:test/test.dart';

InventoryLotSnapshot lot({
  InventoryLotStatus status = InventoryLotStatus.released,
  DateTime? expiryAt,
  int onHand = 1000,
  int reserved = 250,
}) =>
    InventoryLotSnapshot(
      id: 'lot-1',
      productId: 'product-1',
      warehouseId: 'warehouse-1',
      lotCode: 'LOT-001',
      unitCode: 'kg',
      onHandQuantity: InventoryQuantity(coefficient: onHand, scale: 3),
      reservedQuantity: InventoryQuantity(coefficient: reserved, scale: 3),
      receivedAt: DateTime.utc(2026, 1, 1),
      status: status,
      revision: 1,
      expiryAt: expiryAt,
    );

void main() {
  group('InventoryLotSnapshot', () {
    test('derives exact available quantity', () {
      expect(
        lot().availableQuantity,
        InventoryQuantity(coefficient: 750, scale: 3),
      );
    });

    test('requires released status and positive availability', () {
      final instant = DateTime.utc(2026, 2, 1);
      expect(lot().isEligibleAt(instant), isTrue);
      expect(
        lot(status: InventoryLotStatus.quarantined).isEligibleAt(instant),
        isFalse,
      );
      expect(lot(onHand: 1000, reserved: 1000).isEligibleAt(instant), isFalse);
    });

    test('excludes hard expiry at or before the requested instant', () {
      final instant = DateTime.utc(2026, 2, 1);
      expect(
        lot(expiryAt: instant).isEligibleAt(instant),
        isFalse,
      );
      expect(
        lot(expiryAt: DateTime.utc(2026, 2, 2)).isEligibleAt(instant),
        isTrue,
      );
    });

    test('rejects reservation above on-hand quantity', () {
      expect(
        () => lot(onHand: 100, reserved: 101),
        throwsArgumentError,
      );
    });
  });
}
