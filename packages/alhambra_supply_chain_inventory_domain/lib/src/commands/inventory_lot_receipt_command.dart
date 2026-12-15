import '../models/inventory_quantity.dart';
import '../models/inventory_receipt_source.dart';

/// Idempotent request to receive a new lot into an authorized warehouse.
///
/// The caller supplies business references only. The adapter resolves trusted
/// tenant, principal and warehouse access before accepting the receipt.
final class InventoryLotReceiptCommand {
  InventoryLotReceiptCommand({
    required this.idempotencyKey,
    required this.receiptId,
    required this.productId,
    required this.warehouseId,
    required this.lotCode,
    required this.unitCode,
    required this.quantity,
    required this.receivedAt,
    this.expiryAt,
    this.bestBeforeAt,
    this.supplierId,
    this.supplierReference,
    this.source,
  }) {
    _requireText(idempotencyKey, 'idempotencyKey');
    _requireText(receiptId, 'receiptId');
    _requireText(productId, 'productId');
    _requireText(warehouseId, 'warehouseId');
    _requireText(lotCode, 'lotCode');
    _requireText(unitCode, 'unitCode');
    if (quantity.isZero) {
      throw ArgumentError.value(quantity, 'quantity', 'Must be positive.');
    }
    if (supplierId != null) _requireText(supplierId!, 'supplierId');
    if (supplierReference != null) {
      _requireText(supplierReference!, 'supplierReference');
    }
  }

  final String idempotencyKey;
  final String receiptId;
  final String productId;
  final String warehouseId;
  final String lotCode;
  final String unitCode;
  final InventoryQuantity quantity;
  final DateTime receivedAt;
  final DateTime? expiryAt;
  final DateTime? bestBeforeAt;
  final String? supplierId;
  final String? supplierReference;

  /// Optional for compatibility; new integrations should provide source-line identity.
  final InventoryReceiptSource? source;

  static void _requireText(String value, String field) {
    if (value.trim().isEmpty) {
      throw ArgumentError.value(value, field, 'Must not be empty.');
    }
  }
}
