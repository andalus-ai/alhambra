import '../models/inventory_lot_status.dart';

/// Scoped filters for a host-injected Inventory lot read.
///
/// Tenant/workspace/principal scope is intentionally absent: the port
/// implementation must bind it from trusted host context.
final class InventoryLotQuery {
  InventoryLotQuery({
    required this.productId,
    required this.warehouseId,
    required this.asOf,
    List<InventoryLotStatus>? statuses,
    this.limit = 50,
    this.cursor,
  }) : statuses = statuses == null
           ? null
           : List<InventoryLotStatus>.unmodifiable(statuses) {
    if (productId.trim().isEmpty) {
      throw ArgumentError.value(productId, 'productId', 'Must not be empty.');
    }
    if (warehouseId.trim().isEmpty) {
      throw ArgumentError.value(
        warehouseId,
        'warehouseId',
        'Must not be empty.',
      );
    }
    if (limit < 1 || limit > 200) {
      throw ArgumentError.value(limit, 'limit', 'Must be between 1 and 200.');
    }
    if (cursor != null && cursor!.trim().isEmpty) {
      throw ArgumentError.value(cursor, 'cursor', 'Must not be empty.');
    }
    if (statuses != null && statuses.isEmpty) {
      throw ArgumentError.value(
        statuses,
        'statuses',
        'Use null for all statuses or provide at least one.',
      );
    }
  }

  final String productId;
  final String warehouseId;
  final DateTime asOf;
  final List<InventoryLotStatus>? statuses;
  final int limit;
  final String? cursor;
}
