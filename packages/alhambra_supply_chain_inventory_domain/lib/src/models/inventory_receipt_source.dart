/// Origin of an Inventory receipt, distinct from supplier display metadata.
enum InventoryReceiptSourceKind {
  purchaseOrderLine,
  supplierDeliveryLine,
  stockTransferLine,
  productionBatchOutput,
  customerReturnLine,
  openingBalance,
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
