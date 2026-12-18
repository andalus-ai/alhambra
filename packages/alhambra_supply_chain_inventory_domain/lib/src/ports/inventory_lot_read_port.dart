import '../models/inventory_lot_snapshot.dart';
import '../queries/inventory_lot_query.dart';

/// A page of Inventory-owned lot snapshots.
final class InventoryLotPage {
  InventoryLotPage({
    required List<InventoryLotSnapshot> lots,
    this.nextCursor,
  }) : lots = List<InventoryLotSnapshot>.unmodifiable(lots) {
    if (nextCursor != null && nextCursor!.trim().isEmpty) {
      throw ArgumentError.value(nextCursor, 'nextCursor', 'Must not be empty.');
    }
  }

  final List<InventoryLotSnapshot> lots;
  final String? nextCursor;
}

/// Read-only lot access supplied by the trusted host/Inventory adapter.
///
/// The implementation must resolve tenant/workspace scope from trusted
/// composition, authorize the read and never trust scope inferred from query
/// values. This interface does not grant permission by itself.
abstract interface class InventoryLotReadPort {
  Future<InventoryLotPage> listLots(InventoryLotQuery query);
}
