# Alhambra Accounting

Product-neutral, Flutter-independent Accounting domain and persistence contracts.

## Current scope

- Trusted tenant, legal-entity and company persistence scope.
- Chart of Accounts domain records, classification and configuration validation.
- Financial-period definition, inclusive calendar boundaries and lifecycle value object.
- Scoped combined master-data/exact-posting transaction and unit-of-work contracts, optimistic revisions, immutable period audit and transactional outbox.
- Non-ledger Finance snapshot ports, explicitly not authoritative ledger storage.
- Exact-money journal draft and immutable ledger posting models over `ky_money`.
- Versioned exact-money serialization and canonical posting fingerprint.
- Source idempotency, audit and outbox record contracts.
- Exact posting transaction and unit-of-work interfaces.

## Dependencies

- `ky_money` for exact decimal money and currency semantics.
- `crypto` for deterministic SHA-256 content fingerprints.

No Flutter, Riverpod, database, platform, POS, Commerce or product application dependency is allowed in this package.

## Persistence requirements

An implementation of `ExactAccountingPostingUnitOfWork` must provide a real transaction with rollback and concurrency-safe source uniqueness. Ledger posting, source idempotency, immutable audit and outbox writes commit or roll back together. In-memory fixtures and snapshot stores do not satisfy this contract.

CoA code uniqueness, hierarchy integrity, tenant/legal-entity scope and period overlap must be enforced by durable adapters in the same trusted scope. The pure validator is useful for configuration feedback but is not a concurrency-safe uniqueness constraint or posting authorization boundary.

Closing/reopening a period and appending immutable audit evidence must share one durable transaction with the closing journal reference and outbox event. The period value object does not provide authorization or persistence.

The combined master-data unit of work is a contract only; no durable CoA/period adapter is claimed yet. Its exact-only and combined entry points must share one physical transaction engine. Implementations must enforce scoped uniqueness and period-overlap concurrency, optimistic revisions, and atomic aggregate/audit/outbox writes. The existing local period snapshot repository does not satisfy this contract.

The SQLite adapter remains a separate optional package. Server persistence adapters can implement the same contracts without changing Accounting domain models.

## Compatibility

The existing `ky_accounting` package forwards CoA models and validation, exact models and transaction interfaces from this package. Keep those compatibility exports until repository and downstream consumers have migrated.

Legacy double-based journal/ledger models remain separate compatibility APIs. They must not be mixed into the exact posting workflow.

Financial-period close workflow snapshots and audit DTOs remain transitional in `ky_accounting` until their persisted schema and all consumers can be migrated safely. See `Docs/MASTER_DATA_TRANSACTION.md` for durable adapter requirements.

## Validation

Pure Dart tests cover exact arithmetic, versioned serialization, stable fingerprints, source identity, CoA integrity and financial-period lifecycle. Execute package tests and adapter integration tests in CI; passing model tests do not certify database durability, concurrency or authorization.
