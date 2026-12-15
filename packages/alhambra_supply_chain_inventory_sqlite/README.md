# Supply Chain Inventory SQLite adapter

This package implements the first receiving transaction slice against the
shared `alhambra_data.Database` / `DatabaseTransaction` contract. The host
opens and owns the concrete database connection, then supplies it here.

## Ownership and guarantees

- The host owns database path, lifecycle, encryption/backup policy and trusted
  execution-scope resolution.
- The application service checks warehouse scope and delegates authorization
  to the host-provided `InventoryAuthorizationPort`.
- This adapter atomically writes receipt, lot, scoped idempotency outcome,
  audit record and outbox event in one database transaction.
- Identical idempotent replay returns the original lot snapshot. A changed
  fingerprint or duplicate receipt ID fails without writes.
- Outbox rows are durable pending events only. Delivery, lease management,
  retries and dead-letter handling are intentionally delegated to the
  established Alhambra outbox dispatcher pattern; delivery is at-least-once.

## Current source identity limitation

The existing receipt command only models `supplierId` and
`supplierReference`; it does not distinguish source type and source line.
Supplier fields are descriptive metadata only in this slice. They are not
used as a uniqueness key: a delivery note may contain multiple source lines,
and the current command has no source type or line identity. Add a typed
source-reference contract before enforcing external-source uniqueness.

## Limitations

This slice is not a complete Inventory backend. It does not implement
reservation, status transitions, stock movement, outbox dispatch, server-side
multi-device authority, encryption at rest, or cross-device synchronization.
The `received` status is intentional: quality release remains a separate
policy-controlled operation. Run native sqflite integration separately from
the pure-Dart SQLite adapter tests.
