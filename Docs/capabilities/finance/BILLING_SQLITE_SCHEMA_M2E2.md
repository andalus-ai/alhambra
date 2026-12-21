# Billing SQLite Schema — M2-E2

**Status:** Initial schema and migration implementation; no production invoice workflow is enabled.

## Package and host boundary

The optional `modules/finance/ky_billing_sqlite` package applies a Billing-owned schema through the host-injected `alhambra_data.Database` contract. The database must already be open. The host retains ownership of connection lifecycle, encryption, key management, backup and recovery. The adapter does not use SQLite `user_version` and does not modify Accounting tables.

## Schema v1

| Table | Responsibility |
|---|---|
| `billing_schema` | Billing-specific schema version marker. |
| `billing_drafts` | Mutable, revisioned draft payloads. |
| `billing_invoices` | Scoped invoice identity, lifecycle and issued-number metadata. |
| `billing_invoice_snapshots` | Versioned immutable issued-document payload and fingerprint. |
| `billing_numbering_counters` | Tenant/legal-entity/series/period counter state. |
| `billing_issue_idempotency` | Scoped source/request identity and canonical content fingerprint. |
| `billing_audit` | Append-only actor/action evidence. |
| `billing_outbox` | Scoped event identity and versioned payload. |

All authoritative keys and invoice relationships include both tenant and legal entity. Composite foreign keys prevent references across scope boundaries when the host database enables SQLite foreign keys. Unique indexes constrain issued invoice numbers by tenant, legal entity, series and period. Snapshot and audit tables reject update/delete operations.

## Migration behavior

- The schema marker and all v1 DDL execute inside one `Database.transaction`.
- A current v1 database is a no-op.
- A newer schema version or unknown migration path fails closed.
- The migrator does not drop or rewrite unrelated tables.
- The host database remains open and owned by the caller.

## Tests and evidence

The package test suite uses `Sqlite3Database.memory()` from the existing Alhambra Data SQLite adapter. Tests cover initial schema creation, repeat migration, newer-version rejection, tenant/legal-entity foreign-key isolation and immutable snapshot rows. CI runs formatting, analysis and tests on Dart 3.12.0 and stable.

## Explicit non-goals

This milestone does not implement:
- An issued invoice payload contract or a validated snapshot serializer.
- Exact Money persistence/hydration using `BillingInvoiceMoneyTotals`.
- A transaction coordinator for issue, numbering allocation or idempotency replay/conflict.
- Draft/invoice repositories or a `BillingInvoiceReader`.
- Actor authorization, audit/outbox writers, dispatch, leases or retry policy.
- Server relational database support or multi-host coordination.

Do not enable invoice issuance or expose a production reader from schema creation alone. M2-E3 must define the immutable snapshot schema, exact-money/tax evidence serialization and application transaction contracts before adding writers.
