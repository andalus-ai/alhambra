/// Origin of an Inventory receipt, distinct from supplier display metadata.
enum InventoryReceiptSourceKind {
  purchaseOrderLine('purchase_order_line'),
  supplierDeliveryLine('supplier_delivery_line'),
  stockTransferLine('stock_transfer_line'),
  productionBatchOutput('production_batch_output'),
  customerReturnLine('customer_return_line'),
  openingBalance('opening_balance');

  const InventoryReceiptSourceKind(this.code);

  /// Stable persisted/event identifier; do not derive storage values from enum names.
  final String code;
}

/// Stable external source-line identity used to deduplicate receiving.
final class InventoryReceiptSource {
  InventoryReceiptSource({
    required this.kind,
    required this.sourceId,
    required this.sourceLineId,
  }) {
    for (final entry in <String, String>{
      'sourceId': sourceId,
      'sourceLineId': sourceLineId,
    }.entries) {
      if (entry.value.trim().isEmpty) {
        throw ArgumentError.value(entry.value, entry.key, 'Must not be empty.');
      }
    }
  }

  final InventoryReceiptSourceKind kind;
  final String sourceId;
  final String sourceLineId;
}
