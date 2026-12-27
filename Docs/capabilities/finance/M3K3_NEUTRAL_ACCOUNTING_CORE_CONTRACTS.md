# M3-K3 — Neutral Accounting core contracts

## Outcome

Introduces `modules/finance/alhambra_accounting/` as the first product-neutral,
Flutter-independent Alhambra Accounting package boundary. The package currently
owns trusted persistence scope values and non-ledger snapshot storage contracts.

The package intentionally does not yet own journal/ledger models, posting
transactions, chart-of-accounts models, period-close models or database
adapters. Those types still have dependencies on the transitional
`ky_accounting` package and must be extracted in separately reviewed slices.

## Package contract

- Package name: `alhambra_accounting`.
- SDK-only package: no Flutter, Riverpod, UI, database or provider dependency.
- `AccountingPersistenceScope` keeps tenant, legal entity and company identifiers
  distinct and rejects blank values.
- `FinanceSnapshotScope` carries tenant and legal-entity scope for non-ledger
  snapshots; it does not imply ledger transaction guarantees.
- `FinanceSnapshotStore` and `FinanceSnapshotStorage` are explicitly
  non-authoritative snapshot contracts, not a substitute for ACID ledger posting.

## Compatibility

The existing `ky_accounting` source paths re-export the neutral types, and
`ky_accounting` depends on the new package by a local path dependency. Existing
imports through those source files remain valid. No package rename, persisted
payload change, database schema change or Kaysir integration is part of this
milestone.

## Validation

A pure Dart package test covers trimming, required scope values and the
separation of tenant/legal-entity/company identifiers. The repository execution
environment has no Dart or Flutter executable, so formatter, analyzer and test
results must be supplied by CI; do not treat the added test source as executed
evidence.

## Next gate

1. Extract exact posting DTOs and transaction ports into the neutral package
   with their exact-money dependency and stable serialization contracts.
2. Extract CoA and financial-period domain contracts without importing
   Flutter/Riverpod or presentation models.
3. Keep compatibility exports until every repository import, package manifest,
   generated file and consumer is traced.
4. Only then design the shared SQLite/server persistence adapter boundary and
   verify rollback, restart durability, tenant isolation, duplicate replay and
   concurrent period-close/posting behavior.
