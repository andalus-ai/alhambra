# Finance M1-U — host-injected snapshot storage

**Branch:** `feat/finance-host-injected-snapshot-storage-m1u`  
**Scope:** remove compile-time Kaysir storage coupling from the Accounting package and define explicit host composition.

## What changed

- Added the Flutter-independent `FinanceSnapshotStore` and `FinanceSnapshotStorage` contracts.
- Exported the storage contract from the `ky_accounting` public barrel.
- Replaced the seven preference-backed snapshot adapters for journal approvals, accounting policy, bank statements, period close and report release state with the shared host port.
- Kept all seven established storage keys unchanged:
  - `accounting.journal_approval.snapshot.v1`
  - `accounting.policy_profile.snapshot.v1`
  - `accounting.bank_statement.snapshot.v1`
  - `accounting.financial_period_close.snapshot.v1`
  - `accounting.financial_report_release_archive.snapshot.v1`
  - `accounting.financial_report_release_distribution.snapshot.v1`
  - `accounting.financial_report_release_signoffs.snapshot.v1`
- Replaced the posted-ledger Kaysir adapter with a host-owned `PostedLedgerSnapshotStore` injection point. The legacy key remains documented as `accounting.posted_ledger.snapshot.v1`.
- Removed the package's direct `package:kaysir/services/local_database/local_storage_service.dart` imports.
- Changed hydration paths that previously swallowed storage errors to rethrow them.
- Added tests for required host injection and stable journal-approval key selection.

## Security and persistence boundaries

The host implementation of `FinanceSnapshotStorage` must expose a non-empty `FinanceSnapshotScope` (tenant ID plus legal-entity ID) derived from trusted authenticated context and bind each returned store to that scope. It must not infer scope from snapshot payloads, route parameters, UI selection or locale.

The legacy key names are retained as logical migration identifiers. A host adapter must decide how to map them to tenant/company-scoped physical storage and must explicitly read/verify legacy Kaysir payloads before migration. This package does not have the Kaysir implementation or its backing store and therefore does not claim to have migrated existing user data.

The seven snapshots are application state, not a substitute for an authoritative accounting ledger. The posted-ledger port is deliberately separate. It must be supplied by a reviewed transactional adapter; generic preferences and Alhambra's generic non-transactional `LocalStore` are not acceptable authoritative ledger storage.

## Host integration is still required

Both providers fail closed until overridden:
- `financeSnapshotStorageProvider`
- `postedLedgerSnapshotStoreProvider`

This is intentional: a missing storage adapter must not silently appear as a valid empty ledger. The host app must compose a tenant-scoped snapshot adapter and a reviewed posted-ledger adapter before enabling Finance persistence screens. Until that work is merged, this branch is not a complete deployable storage migration.

## Compatibility and rollout gates

1. Identify all host app ProviderScope overrides and runtime composition roots.
2. Implement the Kaysir legacy reader in the host package that still owns access to the old database.
3. Export raw legacy payload fixtures and verify all seven snapshot shapes plus the posted-ledger schemaVersion 1 payload.
4. Migrate to tenant/company-scoped physical keys without changing logical payload fields or enum values.
5. Reconcile record counts, journal approval states, ledger debit/credit totals and period/report release records.
6. Keep legacy source data read-only until verification and backup/restore tests pass.
7. Add corruption, unsupported schema, missing scope, storage failure and retry tests.
8. Confirm every production ProviderScope overrides both storage providers; no unscoped or in-memory production fallback.
9. Keep posted ledger append-only and route corrections through reversal/adjustment postings.

## Validation

- Source edits and key preservation were reviewed against the eight M1-G storage findings.
- Added provider injection tests; local Dart/Flutter tooling was not available, so no local format/analyze/test success is claimed.
- CI must run the package tests and analyzer before merge.
- No snapshot key or serialized payload field was renamed; no user data was migrated or deleted.
- This milestone does not claim durable ledger posting, tenant isolation in a deployed host, encryption, backup/restore or production readiness.
