# Billing Persistence Architecture Decision — M2-E1

**Status:** Architecture decision; no schema, adapter or runtime behavior is implemented in this milestone.
**Scope:** Billing-owned invoice document persistence and the transaction boundary required for issue/numbering/idempotency/audit/outbox.
**Related contracts:** [M2-D3 application read contract](BILLING_APPLICATION_READ_CONTRACT_M2D3.md), [M2-D4 reader source audit](BILLING_HOST_READER_SOURCE_AUDIT_M2D4.md), [M2-D2 host adapter contract](BILLING_HOST_ADAPTER_CONTRACT_M2D2.md).

## Decision

Build Billing persistence as an optional Finance adapter over Alhambra's existing host-injected relational `Database` / `DatabaseTransaction` contract from `packages/alhambra_data`.

For the first embedded/local implementation, the host may supply `Sqlite3Database` from `packages/alhambra_data_sqlite`. Billing must not create another database abstraction, initialize a global database, open/close a host-owned connection, or depend on Accounting's SQLite posting adapter.

The intended package boundary is:

- `ky_billing_domain`: exact invoice totals and immutable domain value contracts.
- `ky_billing_application`: trusted scope and application ports/use cases; no database dependency.
- `ky_billing_persistence` (planned): database-independent persistence transaction/repository contracts, if needed by more than one adapter.
- `ky_billing_sqlite` (planned): optional SQLite schema/migrations and implementation of Billing persistence contracts using the host-injected Alhambra `Database`.
- Host composition: owns database lifecycle, authenticated scope, authorization, key management, backup/restore and plugin activation.
- `ky_accounting_sqlite`: remains exclusively an Accounting posting/ledger adapter.

The planned package names are targets, not packages created by M2-E1.

## Why this reuses Alhambra Data

Verified existing contracts:

- `Database` supports parameterized query/execute and a transaction callback.
- `DatabaseTransaction` exposes query/execute inside that callback.
- `Sqlite3Database` implements the contract, enables foreign keys and WAL for file databases, serializes operations on its connection, and uses `BEGIN IMMEDIATE` / commit / rollback for transactions.
- The generic `LocalStore` and `KeyValueStore` contracts do not expose a transaction, tenant/legal-entity scope or relational constraints and are not suitable for authoritative invoice records.
- `alhambra_data_sqlite` already owns the reusable SQLite engine integration; Billing should not add another raw sqlite3 connection pool or database lifecycle manager.

The generic Database API does not itself promise encryption, cross-process authorization, backup/restore, server-database portability or multi-host coordination. Concrete host/backend guarantees must be documented and tested.

## Ownership and record model

Billing owns invoice-document truth, not the downstream receivable or general ledger:

| Record | Owner / rule |
|---|---|
| Invoice draft | Billing; mutable only while in a draft/editable state. |
| Issued invoice snapshot | Billing; immutable, versioned, reproducible representation of what was issued. |
| Invoice numbering reservation | Billing policy and persistence transaction; unique within tenant + legal entity + numbering series + period. |
| Issue idempotency record | Billing; unique within trusted tenant/legal entity and stable source/request identity. |
| Billing audit record | Billing; append-only evidence of issue and permitted lifecycle actions. |
| Billing outbox event | Billing; committed atomically with the invoice snapshot and idempotency evidence. |
| Receivable balance/allocation | Accounts Receivable capability; not duplicated in Billing tables. |
| Journal/ledger posting | Accounting capability; not written by Billing persistence. |
| Payment execution/settlement | Payment capability; not implemented by Billing. |
| Tax determination | Tax capability; Billing stores the approved calculation/evidence snapshot needed to reproduce the issued document, not a second tax engine. |
| Party master identity | Customer/Identity; Billing stores stable party references and the legally required issued-document snapshot. |

## Required relational scope

Every authoritative Billing row must have non-null `tenant_id` and `legal_entity_id`. Queries and relationships must constrain both together. Composite foreign keys/unique constraints should repeat the scope where they protect cross-entity relationships.

The authenticated host resolves actor, tenant and legal entity. Application services authorize the actor for the operation before persistence. A caller-provided `BillingScope` is context, not a permission grant. A database adapter must reject blank scope and must not infer legal entity from tenant, invoice payload, route state or current UI selection.

Do not reuse null-to-default scope conventions from generic record stores. A missing scope is an error, never a global or default tenant.

## Issue transaction

The issue application service is responsible for validating the request and authorizing the actor. One database transaction must then perform the durable issue operation:

1. Recheck/lock the applicable numbering-series state and reserve the next number atomically.
2. Resolve the full idempotency identity and compare the canonical request fingerprint.
3. If an identical committed request already exists, return its original issue result without creating another invoice, number, audit event or outbox event.
4. If the identity exists with a different fingerprint, return a typed conflict; never overwrite the prior issue.
5. Persist the immutable issued invoice snapshot and its schema version.
6. Persist the idempotency record and its link to the issued invoice.
7. Persist append-only audit evidence, including actor and trusted scope.
8. Persist the outbox event with a stable event ID and versioned payload.
9. Commit all writes together. Return a durable issue receipt only after commit.

Any failure before commit rolls back the invoice snapshot, number reservation, idempotency, audit and outbox together. Outbox delivery is post-commit and at-least-once; dispatcher leases/retries/dead-letter/publishing remain a separate concern. Consumers deduplicate by stable event ID.

Draft persistence may use a separate transaction and mutable draft records; it must never mutate an already issued snapshot.

## Exact monetary representation

- Persist `BillingInvoiceMoneyTotals` through its versioned exact-money JSON contract; coefficient values remain decimal strings, never JSON floating-point numbers.
- Persist currency code and scale as part of each Money value. Never infer currency or scale from locale, tenant defaults or a UI display formatter.
- The issued snapshot must retain line-level calculation evidence, tax mode/rates/evidence references, discount allocation and rounding policy needed to reproduce the document. The exact shape requires a separate reviewed schema before implementation.
- Unknown schema versions, malformed Money payloads, mixed currencies, inconsistent totals and unsupported lifecycle statuses fail closed or are quarantined.
- No automatic conversion from legacy `double` invoice, draft, issue-plan, line-item or payment-schedule fields is authorized.

## Schema and migration policy

The first SQLite adapter should own a dedicated Billing schema marker and versioned migration sequence. It must not modify `PRAGMA user_version`, Accounting tables or legacy Billing JSON.

At minimum, the schema design must cover:
- invoice aggregate/header with tenant + legal entity + stable invoice ID;
- mutable draft state separated from immutable issued snapshot;
- versioned snapshot payload and content fingerprint;
- scoped numbering series/counter and unique issued number;
- issue idempotency records with unique scoped source identity;
- append-only audit;
- transactional outbox;
- indexes for tenant/legal-entity/status/issued-date and scoped outbox ordering.

Foreign keys and unique constraints must enforce scope consistency where supported. Migration must reject a database schema newer than the adapter, run atomically, and preserve unknown/legacy data rather than silently rewriting it.

## Deployment profile

- SQLite is an embedded/single-host option, not the default for multi-instance services.
- Multi-host deployments require a server relational adapter with equivalent transactions, uniqueness, locking/concurrency and tenant/legal-entity constraints.
- The host owns database open/close lifecycle, encryption/key management, backup/restore, filesystem placement and operational monitoring.
- Plain SQLite/WAL is not proof of at-rest encryption. Do not claim encrypted storage without a vetted platform-specific encryption and recovery design.
- Offline clients may keep explicitly non-authoritative drafts/queues; offline state must not issue authoritative invoices or reserve final legal invoice numbers without a server-authoritative protocol.

## Acceptance gates for M2-E2 implementation

1. Confirm exact public API and compatibility of `Database` / `DatabaseTransaction`; host injects an already-open database.
2. Define stable invoice ID, numbering series identity and idempotency identity (including event/request version).
3. Define the issued snapshot schema and exact Money/tax evidence serialization.
4. Implement migration marker, schema creation, scoped constraints and query indexes.
5. Implement a Billing-specific unit of work that keeps issue writes in one `Database.transaction`.
6. Test commit/rollback at every write boundary, same-fingerprint replay, changed-fingerprint conflict, duplicate concurrent numbering/idempotency, tenant and legal-entity isolation, unknown schema/status, exact-money round trip, close/reopen durability and migration from an existing unrelated database.
7. Prove authorization is applied by the application service and that no data is returned when the host has not configured required services.
8. Document SQLite single-host limits and keep the server adapter as a separate implementation.

No production reader or issue flow should be enabled until those tests pass. The optional `ky_billing_plugin` remains deferred until a real authorized reader and persistence adapter are available.
