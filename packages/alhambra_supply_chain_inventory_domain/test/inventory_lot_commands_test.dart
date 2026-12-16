import 'package:alhambra_supply_chain_inventory_domain/alhambra_supply_chain_inventory_domain.dart';
import 'package:test/test.dart';

void main() {
  group('Inventory lot commands', () {
    test('receipt requires a positive quantity and stable identities', () {
      expect(
        () => InventoryLotReceiptCommand(
          idempotencyKey: 'receipt-1',
          receiptId: 'grn-1',
          productId: 'product-1',
          warehouseId: 'warehouse-1',
          lotCode: 'lot-1',
          unitCode: 'kg',
          quantity: InventoryQuantity(coefficient: 0, scale: 3),
          receivedAt: DateTime.utc(2026),
        ),
        throwsArgumentError,
      );
    });

    test('status transition requires a revision and cannot reset to received', () {
      expect(
        () => InventoryLotStatusChangeCommand(
          idempotencyKey: 'status-1',
          lotId: 'lot-1',
          expectedRevision: 0,
          targetStatus: InventoryLotStatus.received,
          occurredAt: DateTime.utc(2026),
        ),
        throwsArgumentError,
      );
      expect(
        () => InventoryLotStatusChangeCommand(
          idempotencyKey: 'status-2',
          lotId: 'lot-1',
          expectedRevision: -1,
          targetStatus: InventoryLotStatus.recalled,
          occurredAt: DateTime.utc(2026),
        ),
        throwsArgumentError,
      );
    });

    test('reservation command requires positive exact quantity', () {
      expect(
        () => InventoryLotReservationCommand(
          idempotencyKey: 'reserve-1',
          productId: 'product-1',
          warehouseId: 'warehouse-1',
          unitCode: 'kg',
          quantity: InventoryQuantity(coefficient: 0, scale: 3),
          requestedAt: DateTime.utc(2026),
        ),
        throwsArgumentError,
      );
    });

    test('reservation requires allocations to reconcile exactly', () {
      expect(
        () => InventoryLotReservation(
          id: 'reservation-1',
          idempotencyKey: 'reserve-1',
          productId: 'product-1',
          warehouseId: 'warehouse-1',
          unitCode: 'kg',
          quantity: InventoryQuantity(coefficient: 1000, scale: 3),
          allocations: [
            InventoryLotAllocation(
              lotId: 'lot-1',
              quantity: InventoryQuantity(coefficient: 600, scale: 3),
              lotRevision: 1,
            ),
          ],
          createdAt: DateTime.utc(2026),
        ),
        throwsArgumentError,
      );
    });

    test('fulfilled reservation requires a fulfillment timestamp', () {
      expect(
        () => InventoryLotReservation(
          id: 'reservation-fulfilled',
          idempotencyKey: 'reserve-fulfilled',
          productId: 'product-1',
          warehouseId: 'warehouse-1',
          unitCode: 'kg',
          quantity: InventoryQuantity(coefficient: 1000, scale: 3),
          allocations: [
            InventoryLotAllocation(
              lotId: 'lot-1',
              quantity: InventoryQuantity(coefficient: 1000, scale: 3),
              lotRevision: 2,
            ),
          ],
          createdAt: DateTime.utc(2026),
          status: InventoryLotReservationStatus.fulfilled,
        ),
        throwsArgumentError,
      );
      final fulfilled = InventoryLotReservation(
        id: 'reservation-fulfilled',
        idempotencyKey: 'reserve-fulfilled',
        productId: 'product-1',
        warehouseId: 'warehouse-1',
        unitCode: 'kg',
        quantity: InventoryQuantity(coefficient: 1000, scale: 3),
        allocations: [
          InventoryLotAllocation(
            lotId: 'lot-1',
            quantity: InventoryQuantity(coefficient: 1000, scale: 3),
            lotRevision: 2,
          ),
        ],
        createdAt: DateTime.utc(2026),
        status: InventoryLotReservationStatus.fulfilled,
        fulfilledAt: DateTime.utc(2026, 1, 2),
      );
      expect(fulfilled.status, InventoryLotReservationStatus.fulfilled);
      expect(fulfilled.fulfilledAt, DateTime.utc(2026, 1, 2));
    });

    test('reservation freezes allocations and validates total', () {
      final allocations = [
        InventoryLotAllocation(
          lotId: 'lot-1',
          quantity: InventoryQuantity(coefficient: 600, scale: 3),
          lotRevision: 2,
        ),
        InventoryLotAllocation(
          lotId: 'lot-2',
          quantity: InventoryQuantity(coefficient: 400, scale: 3),
          lotRevision: 4,
        ),
      ];
      final reservation = InventoryLotReservation(
        id: 'reservation-1',
        idempotencyKey: 'reserve-1',
        productId: 'product-1',
        warehouseId: 'warehouse-1',
        unitCode: 'kg',
        quantity: InventoryQuantity(coefficient: 1000, scale: 3),
        allocations: allocations,
        createdAt: DateTime.utc(2026),
      );
      allocations.clear();

      expect(reservation.allocations, hasLength(2));
      expect(
        reservation.allocations.fold<int>(
          0,
          (sum, allocation) => sum + allocation.quantity.coefficient,
        ),
        1000,
      );
    });
  });
}
