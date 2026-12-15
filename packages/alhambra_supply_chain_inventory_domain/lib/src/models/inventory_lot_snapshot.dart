import 'inventory_lot_status.dart';
import 'inventory_quantity.dart';

/// Immutable Inventory-owned lot read model.
///
/// IDs are opaque references. This DTO does not establish ownership,
/// authorization or trusted tenant/workspace scope.
final class InventoryLotSnapshot {
  InventoryLotSnapshot({
    required this.id,
    required this.productId,
    required this.warehouseId,
    required this.lotCode,
    required this.unitCode,
    required this.onHandQuantity,
    required this.reservedQuantity,
    required this.receivedAt,
    required this.status,
    required this.revision,
    this.expiryAt,
    this.bestBeforeAt,
    this.supplierId,
    this.supplierReference,
  }) {
    _requireText(id, 'id');
    _requireText(productId, 'productId');
    _requireText(warehouseId, 'warehouseId');
    _requireText(lotCode, 'lotCode');
    _requireText(unitCode, 'unitCode');
    if (onHandQuantity.scale != reservedQuantity.scale) {
      throw ArgumentError('On-hand and reserved quantity scales must match.');
    }
    if (reservedQuantity.coefficient > onHandQuantity.coefficient) {
      throw ArgumentError('Reserved quantity cannot exceed on-hand quantity.');
    }
    if (revision < 0) {
      throw ArgumentError.value(revision, 'revision', 'Must be >= 0.');
    }
    if (supplierId != null) _requireText(supplierId!, 'supplierId');
    if (supplierReference != null) {
      _requireText(supplierReference!, 'supplierReference');
    }
  }

  final String id;
  final String productId;
  final String warehouseId;
  final String lotCode;
  final String unitCode;
  final InventoryQuantity onHandQuantity;
  final InventoryQuantity reservedQuantity;
  final DateTime receivedAt;
  final InventoryLotStatus status;
  final int revision;
  final DateTime? expiryAt;
  final DateTime? bestBeforeAt;
  final String? supplierId;
  final String? supplierReference;

  InventoryQuantity get availableQuantity =>
      onHandQuantity.subtract(reservedQuantity);

  /// Eligibility at [instant] using the lot's hard expiry only.
  ///
  /// Best-before remains advisory metadata. The owning service may apply
  /// stricter product, jurisdiction or operational policies.
  bool isEligibleAt(DateTime instant) =>
      status == InventoryLotStatus.released &&
      !availableQuantity.isZero &&
      (expiryAt == null || expiryAt!.isAfter(instant));

  static void _requireText(String value, String field) {
    if (value.trim().isEmpty) {
      throw ArgumentError.value(value, field, 'Must not be empty.');
    }
  }
}
