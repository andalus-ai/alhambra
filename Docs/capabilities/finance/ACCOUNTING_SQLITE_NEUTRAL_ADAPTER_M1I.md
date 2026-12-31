# Accounting SQLite Neutral Adapter Extraction — M1i

**Status:** additive package-boundary implementation; CI validation pending.
**Scope:** exact-money SQLite posting and Accounting master-data persistence.
**Compatibility:** legacy double-based SQLite adapter remains in ky_accounting_sqlite.

## Decision

The exact-money posting and master-data SQLite implementations now live in the new package:

- modules/finance/alhambra_accounting_sqlite

The package depends only on alhambra_accounting and sqlite3. It has no Flutter, Riverpod, ky_accounting, application-shell or product dependency. The exact adapter and master-data UoW are therefore available to neutral Accounting consumers without importing the transitional Flutter application package.

The existing ky_accounting_sqlite package remains as a compatibility package. It retains the legacy double-based SqliteAccountingPostingUnitOfWork, continues to depend on ky_accounting for its legacy model and port contract, and forwards the exact posting/master-data public APIs from alhambra_accounting_sqlite through its existing public barrel. New neutral consumers should depend directly on alhambra_accounting_sqlite.

## Changes

1. Added alhambra_accounting_sqlite/pubspec.yaml with only the neutral Accounting contract and SQLite runtime dependencies. ky_money is declared as a direct development dependency for exact-money test fixtures.
2. Moved SqliteExactAccountingPostingUnitOfWork and SqliteAccountingMasterDataUnitOfWork source into the neutral package without changing implementation bodies.
3. Moved/copy-adapted exact posting, master-data and schema tests to import the neutral package and neutral Accounting barrel.
4. Updated ky_accounting_sqlite to depend on alhambra_accounting_sqlite and forward its public exact/master-data APIs.
5. Removed the duplicate exact/master-data source files from ky_accounting_sqlite. Its legacy double-based implementation remains in place.
6. Updated Finance package documentation and the legacy package README to distinguish the neutral adapter from the compatibility package.

## Compatibility guarantees

- No SQLite schema version or table name changes.
- The exact_accounting_schema marker remains at version 2.
- PRAGMA user_version and the legacy schema v1 remain unchanged.
- No legacy LedgerPosting JSON, enum names, numeric values, timestamps, null fields or payloads are rewritten.
- No database file or persisted row is migrated, copied, deleted or inferred.
- Exact posting, idempotency, audit, outbox, transaction lifecycle and tenant/company scope behavior remain in the moved implementation.
- Master-data scope, optimistic revision, period-overlap, immutable audit and transaction/outbox behavior remain in the moved implementation.
- Existing imports through package:ky_accounting_sqlite/ky_accounting_sqlite.dart continue to resolve the exact/master-data API through the forwarding export.

The source bodies for the exact posting and master-data adapters were moved without semantic edits. The exact tests were adjusted to import the neutral domain contracts directly; the existing legacy package test suite continues to exercise the compatibility barrel.

## Dependency direction after extraction

- alhambra_accounting_sqlite -> alhambra_accounting + sqlite3
- ky_accounting_sqlite -> alhambra_accounting_sqlite + ky_accounting + sqlite3
- ky_accounting -> alhambra_accounting (existing compatibility direction)

There is no dependency from alhambra_accounting_sqlite back to ky_accounting or ky_accounting_sqlite. The legacy package remains necessary only for legacy double-based callers until consumer and deployment retirement gates are satisfied.

## Validation and limitations

The package includes the existing exact posting, master-data and schema tests under the neutral package, while the legacy package retains its own compatibility tests. GitHub Actions must validate package resolution, analysis, tests and architecture checks against this PR head before the extraction is considered validated. No local Dart/Flutter test execution is claimed.

This PR does not establish external consumer closure, production host composition, deployed database ownership, backup/restore qualification or authorization correctness. It does not retire ky_accounting, the legacy SQLite adapter, any host storage, or persisted data. SQLite remains an embedded/single-host adapter.

## Next gate

After CI passes, inspect downstream package imports and host composition to identify whether the neutral package can be consumed directly. Keep the legacy facade until actual consumers are migrated and compatibility is verified. Do not remove the legacy double-based adapter or its fixture tests based only on this extraction.
