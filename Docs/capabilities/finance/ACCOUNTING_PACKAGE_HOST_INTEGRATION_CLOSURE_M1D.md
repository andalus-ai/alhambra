# Accounting Package and Host-Integration Closure Audit (M1d)

**Status:** documentation-only package-manifest and integration audit.  
**Evidence baseline:** `main` at `e7cefc581ddea0e8c6fe17675e540c6b008dba21` (2026-12-31).  
**Scope:** Finance package manifests, `alhambra_app` composition, public barrels, Accounting route registration source, and the two SQLite posting adapters.

## Executive findings

1. The current `alhambra_app/pubspec.yaml` does **not** depend on `ky_accounting`, `ky_accounting_sqlite` or `alhambra_accounting`. Its declared dependencies are the neutral workbench and selected optional Commerce/POS/Project packages. The current app manifest therefore provides no direct Accounting host-composition path.
2. Within the 17 Finance package manifests inspected, `ky_accounting_sqlite` is the only manifest that directly depends on `ky_accounting`. This dependency exists for its legacy posting adapter, not for its exact-money adapter.
3. The SQLite package currently combines two adapter generations behind one barrel:
   - `SqliteAccountingPostingUnitOfWork` imports the legacy `package:ky_accounting/ky_accounting.dart` contracts.
   - `SqliteExactAccountingPostingUnitOfWork` imports only `package:alhambra_accounting/alhambra_accounting.dart` and SQLite.
   Its package manifest and barrel bundle both surfaces, so removing the legacy dependency requires an explicit compatibility decision and package/export/test split.
4. `ky_accounting` contains a legacy route-registration source file that imports `package:kaysir/... ` and `go_router`. The current Alhambra app manifest does not compose this feature. Treat it as a legacy host integration artifact, not proof that Accounting is registered in the current Alhambra workbench.
5. Host-injected snapshot providers in `ky_accounting` fail closed unless the host supplies storage. The current app manifest does not supply the Accounting package or its provider overrides. The financial-period-close repository inspected here is in-memory by default; it is not durable close evidence.
6. The available repository code-search index returned no usable matches for the Accounting package/import/provider queries. This audit therefore makes **no claim of complete repository-wide source closure** and does not infer zero dynamic, external, or deployed consumers.

## Manifest evidence

The repository tree at the evidence revision contains 120 `pubspec.yaml` manifests. The 17 Finance manifests were inspected individually.

Relevant Finance dependency edges:

| Package | Relevant declared dependencies | Interpretation |
|---|---|---|
| `alhambra_accounting` | `ky_money`, `crypto` | Flutter-independent domain/contract package |
| `ky_accounting` | `alhambra_accounting`, `ky_money`, `alhambra_ui`, Flutter/Riverpod and report/export dependencies | Transitional Flutter application/UI and compatibility package |
| `ky_accounting_sqlite` | `alhambra_accounting`, `ky_accounting`, `sqlite3` | Combined legacy + exact SQLite adapter package |
| `ky_money` | no Finance package dependency | Shared exact monetary contract |
| `alhambra_finance_cash` and its application/SQLite packages | `ky_money` and neutral storage/domain dependencies | Separate Finance Cash capability; no Accounting dependency |

No other direct `ky_accounting` dependency was found among the 17 inspected Finance manifests. This is a bounded manifest result, not a source-import proof for all 120 manifests.

### Current workbench composition

`alhambra_app/pubspec.yaml` declares `alhambra_profile`, `alhambra_ui`, localization, Commerce/POS domain/storage, data, plugin, workspace and SDK packages. It does not declare any of the three Accounting packages. The current app source inventory also contains no Accounting feature directory or Accounting package route host.

This does not prohibit a future Accounting plugin. It means a future integration should be additive and explicit: plugin metadata/manifest, capability dependency declaration, host-owned trusted context, storage adapter overrides and route registration should be composed at the product/plugin boundary—not imported into the neutral workbench core.

## SQLite adapter boundary

### Legacy adapter

`modules/finance/ky_accounting_sqlite/lib/src/sqlite_accounting_posting_unit_of_work.dart` imports:

- `sqlite3`;
- `package:ky_accounting/ky_accounting.dart`.

It implements the legacy `AccountingPostingUnitOfWork` contract and writes the legacy `accounting_postings` table family with its own schema version. Its package test imports legacy `ky_accounting` models and transaction contracts.

### Exact-money adapter

`modules/finance/ky_accounting_sqlite/lib/src/sqlite_exact_accounting_posting_unit_of_work.dart` imports:

- `sqlite3`;
- `package:alhambra_accounting/alhambra_accounting.dart`.

It implements `ExactAccountingPostingUnitOfWork` and uses the separate `exact_accounting_*` table family and migration marker. It does not import `ky_accounting` in its implementation.

The current `ky_accounting_sqlite.dart` public barrel exports both adapters. Therefore:
- the exact implementation is already domain-facing and does not need the Flutter application package;
- the combined package still needs `ky_accounting` for the legacy implementation and legacy tests;
- simply deleting the manifest dependency would break package resolution and the legacy public API/test surface;
- moving the legacy implementation into a compatibility package is a plausible next design, but only after checking all public imports, package consumers, schema owners and supported legacy database usage.

**Do not merge the legacy and exact table families or rewrite old payloads.** They are separate compatibility surfaces with different model contracts.

## Route and host-integration evidence

`ky_accounting/lib/accounting/accounting_features.dart` defines an `AccountingFeatures` route registrar and route builders for workspace, chart of accounts, journal approval, GL, trial balance, financial statements and period close. The file imports `package:kaysir/features/finance/accounting/...`, `go_router` and `ky_core`. Its route paths are defined in the package's `AccountingPath`.

This is evidence of a legacy host integration shape, not current Alhambra plugin registration. The current `alhambra_app` manifest has no `ky_accounting` dependency and the current workbench tree does not contain an Accounting route adapter. No supported runtime reachability from the current Alhambra app is established.

Before any route migration, identify the actual owning host, translate the old feature registrar into the Alhambra plugin API, and preserve deep links/query parameters only where an active consumer is verified. Do not carry Kaysir or `ky_core` imports into the neutral workbench.

## Persistence and lifecycle boundary

- `financeSnapshotStorageProvider` throws unless the host supplies a `FinanceSnapshotStorage` implementation with trusted tenant and legal-entity scope.
- `postedLedgerSnapshotStoreProvider` throws unless the host supplies an approved `PostedLedgerSnapshotStore`; generic preferences are explicitly not accepted as authoritative ledger storage.
- `postedLedgerRepositoryProvider` wraps the injected store; it does not provide durable storage by itself.
- The inspected `FinancialPeriodCloseRepository` interface has an `InMemoryFinancialPeriodCloseRepository` implementation. It copies records and audit events into in-memory collections and offers no durability or transactional guarantee.
- The `alhambra_accounting` README states that a durable `AccountingMasterDataUnitOfWork` adapter is not yet claimed. The local period snapshot repository does not satisfy that contract.
- The current Alhambra app does not compose these providers or adapters.

Consequently, do not treat package presence, exact SQLite posting tests, or an in-memory close repository as proof of a deployed Accounting host, migrated user data, or durable period-close lifecycle.

## Consumer-closure limits

- The 120-manifest repository inventory and 17 Finance manifest inspection establish declared package dependencies only within the inspected scope.
- The current workbench app manifest is directly inspectable and does not declare Accounting dependencies.
- GitHub code-search queries for package imports, route registration and provider names returned no usable result set. Search-index absence is not evidence that source references are absent.
- No complete scan of every Dart file, generated source, dynamic plugin manifest, downstream repository, release artifact or deployed application was available.
- External consumers, deployed installations, local database files, persisted snapshots and runtime route registration remain unknown.

Before a breaking package split or retirement, collect:
1. a full source import/export/part graph for `package:ky_accounting` and `package:ky_accounting_sqlite`, including generated files and relative imports;
2. plugin catalog/manifest and app route/provider composition across every supported host;
3. a persisted-format inventory: SQLite file locations, schema versions, table rows, logical snapshot keys, serialized payload versions and backup/restore behavior;
4. downstream repository and release-artifact consumer inventory;
5. migration dry-runs with rollback and before/after reconciliation.

## Recommended next sequence

1. Keep `alhambra_accounting` as the product-neutral domain and contract package.
2. Keep `ky_accounting` as a transitional Flutter/application compatibility package until full source and external consumer closure is proven. Do not rename it in place.
3. Consider splitting the SQLite package into a domain-only exact adapter and a separately named legacy compatibility adapter. Preserve the current package barrel as a forwarding/deprecation surface during migration; decide only after consumer and database compatibility evidence.
4. Complete the durable master-data unit-of-work adapter and conformance tests (transaction rollback, concurrency, tenant/legal-entity scope, uniqueness, period overlap, optimistic revisions, audit and outbox) before moving period-close persistence.
5. Integrate Accounting into Alhambra only through an optional plugin/capability composition. Keep the neutral workbench independent of Finance.
6. Treat the old `AccountingFeatures` route registrar as legacy until an active host and consumer are verified. Migrate paths and query semantics with explicit compatibility tests.
7. Keep Cash, Billing, Accounting and product POS composition separate; shared Money remains the common primitive.

## Validation and non-goals

- Documentation-only; no source, package manifest, database schema, migration, route or public API was changed.
- Manifest inspection: 17 Finance manifests plus the current `alhambra_app/pubspec.yaml`.
- Source inspection: public barrels, route registrar/path, both SQLite adapter implementations and representative tests, storage providers and financial-period-close repository.
- No Flutter/Dart commands or database migration tests were run in this documentation-only milestone.
- This audit does not authorize removing `ky_accounting`, changing legacy database tables, migrating user data, or claiming repository-wide source closure.
