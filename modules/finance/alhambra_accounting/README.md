# Alhambra Accounting

Product-neutral, Flutter-independent Accounting domain and persistence contracts.

## Current scope

- Trusted tenant, legal-entity and company persistence scope.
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

The SQLite adapter remains a separate optional package. Server persistence adapters can implement the same contract without changing Accounting domain models.

## Compatibility

The existing `ky_accounting` package forwards exact models and transaction interfaces from this package. Keep those compatibility exports until repository and downstream consumers have migrated.

Legacy double-based journal/ledger models remain separate compatibility APIs. They must not be mixed into the exact posting workflow.

## Validation

Pure Dart tests cover exact arithmetic, versioned serialization, stable fingerprints and source identity. Execute package tests and adapter integration tests in CI; a passing model test does not certify database durability or concurrency.
