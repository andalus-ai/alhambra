# alhambra_accounting_sqlite

Optional SQLite persistence adapter for the product-neutral alhambra_accounting domain and persistence contracts.

## Scope

This package owns the SQLite implementations of:
- ExactAccountingPostingUnitOfWork for exact-money ledger postings and their idempotency, audit and outbox records.
- AccountingMasterDataUnitOfWork for scoped chart-of-accounts and financial-period persistence, including revisions, immutable audit evidence and transactional outbox messages.

The adapter depends only on alhambra_accounting and sqlite3. It has no Flutter, Riverpod, ky_accounting, application-shell or product dependency.

## Compatibility and storage

The exact adapter retains the dedicated exact_accounting_schema marker and the existing schema version 2 table family. It does not change PRAGMA user_version, legacy posting tables, or legacy double-based JSON payloads. Master-data operations share the exact posting SQLite connection and transaction engine.

The extraction is a source/package-boundary change only. It does not migrate, rewrite, infer, or delete existing database records. Existing schema names, constraints, serialization, transaction semantics and migration behavior remain unchanged.

## Host responsibilities

- Construct persistence scope from trusted authenticated host context.
- Enforce authorization and accounting policy in the application/host layer.
- Treat SQLite as embedded/single-host persistence; use another adapter for multi-host services.
- Operate outbox delivery, retries and deduplication outside this persistence adapter.
- Back up and restore the database using host-owned operational procedures.

## Validation

Run dart test from this package directory. Tests cover exact posting transactions, tenant/company scope, rollback, idempotency, transaction-handle lifecycle, schema upgrade preservation, master-data revisions, period overlap, immutable audit and file reopen.