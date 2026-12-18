# Supply Chain Inventory typed receipt source identity — M24

## Delivered scope

M24 adds InventoryReceiptSource to the pure-Dart Inventory domain contract. It carries a typed source kind, stable source aggregate/document ID and stable source-line/output ID.

The source reference is optional on the existing receipt command for compatibility. New upstream integrations should provide it. Supplier ID/reference remain descriptive metadata and are not treated as unique source identity.

The application fingerprint includes all three typed source fields. A changed source identity therefore conflicts when an idempotency key is reused.

## Persistence and migration

SQLite schema v2 adds nullable source_type, source_id and source_line_id columns to inventory_receipt, plus a partial unique index scoped by the existing tenant/workspace partition. Historical receipts remain readable with null source identity; no source IDs are fabricated during migration.

A repeated source line in the same scope is rejected as InventoryReceiptSourceConflict. Different lines in one document are accepted. The same source line in a different tenant/workspace partition is independent. Identical request replay still returns the original lot before source uniqueness is evaluated.

## Source mapping rules

| Upstream capability | Source kind | Identity |
|---|---|---|
| Purchasing receipt | purchaseOrderLine | Purchase order ID + purchase order line ID |
| Supplier delivery receipt | supplierDeliveryLine | Delivery document ID + delivery line ID |
| Inter-warehouse transfer receipt | stockTransferLine | Transfer ID + transfer line ID |
| F&B finished production output | productionBatchOutput | Production batch ID + output line ID |
| Customer return receipt | customerReturnLine | Return authorization ID + return line ID |
| Opening stock migration | openingBalance | Migration/balance batch ID + balance row ID |

The mapping is a contract guide, not a claim that every upstream workflow currently exists or has been integrated. The owning upstream capability must provide immutable identifiers. Do not derive line IDs from row position, product code, supplier reference, lot code or display text.

## F&B boundary

F&B production uses productionBatchOutput only when finished goods are received into Inventory. Recipe ingredient demand continues through the existing host-injected Inventory reservation/disposition boundary. Ingredient consumption and waste are not receipt events. F&B does not own receiving persistence, stock balances or source uniqueness.

## Validation

Added tests cover typed source-line duplicate rejection, distinct lines in the same document, tenant/workspace isolation and v1-to-v2 schema upgrade. Existing transaction, idempotency and rollback tests remain in place.

The Dart SDK is unavailable in this workflow; formatting, analysis and package tests have not been executed here. CI results must be checked on the M24 pull request before treating the code as validated.
