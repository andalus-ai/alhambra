# Legacy Finance Accounting and Closing Source Audit (M1c)

**Status:** source and ownership audit; documentation-only.  
**Scope:** `modules/finance/ky_accounting/`, `modules/finance/ky_accounting_sqlite/`, `modules/finance/financial_closing/`, compared with `modules/finance/alhambra_accounting/` and the existing Accounting/GL/financial-statement trees.  
**Evidence baseline:** repository `main` at `e7cefc581ddea0e8c6fe17675e540c6b008dba21` (2026-12-31).

## Executive disposition

1. **Do not retire or relocate `ky_accounting` as a whole.** It is a large, active transitional package containing application/UI, legacy workflows, exact-posting compatibility exports, adapters, repository contracts, report governance and period-close work. Its intended Accounting ownership overlaps with the new neutral Accounting domain, but the code is not yet a clean replaceable UI shell.
2. **Keep `alhambra_accounting` as the canonical Flutter-independent domain/contract boundary.** It already owns scoped chart-of-accounts records, financial periods, exact-money journal/ledger contracts, transaction ports, fingerprints, idempotency/audit/outbox records and validation.
3. **Keep `ky_accounting_sqlite` optional and distinct from the domain.** It provides SQLite posting persistence and schema work, but its manifest still depends on `ky_accounting`; this is a package-boundary coupling to review, not permission to move it blindly.
4. **Treat `financial_closing` as a legacy standalone report/form prototype, not the authoritative period-close workflow.** The Accounting application already contains typed period-close, posting-guard, audit, report-release and financial-statement services/models. Reuse/reporting integration must be decided against those contracts, not by importing the standalone demo.
5. **No source move, deletion, dependency change, migration, API change or baseline change is proposed.** External consumers, deployed app usage and local user data remain unverified.

## Inventory and source evidence

### `ky_accounting`

- The package tree contains **589 Dart files** (563 under `lib/` and 26 under `test/` at the inspected revision).
- It is a Flutter package with Riverpod/UI, navigation, reports/export, application state, legacy models/workflows and exact posting code. Its README explicitly describes it as transitional and not independently deployable until host storage composition and consumer/test boundaries are verified.
- The public `ky_accounting.dart` barrel exports exact journal/ledger types, posting transaction ports, the master-data transaction port, exact posting coordinator/context validation and finance snapshot storage contracts. These are compatibility-facing exports; do not remove until all downstream importers have migrated.
- The exact posting coordinator is application orchestration over authorization, trusted context validation and an injected exact-accounting unit of work. It checks source idempotency and payload fingerprints, returns identical replays and rejects conflicting/corrupt state. It is not itself proof that a host adapter satisfies transactional durability.
- The package README records seven non-ledger snapshot stores and a posted-ledger snapshot store as host-injected providers, failing closed by default. It explicitly says logical snapshot keys/payload shapes are retained and historical data has not been claimed migrated. Legacy local adapters still refer to a product-specific Kaysir storage service; the README calls this an invalid dependency and says not to restore it.
- The README keeps legacy double-based journal/ledger APIs separate from exact-money posting. Transitional financial-period close workflow snapshots/audit DTOs remain in this package until schema and consumer migration are proven.
- Tests cover exact contracts/coordinator/context validation, posting transaction conformance, persistence scope, ledger period validation, local posted-ledger behavior and multiple close/report repositories/providers/widgets. This is meaningful test surface; do not treat the package as an unused demo.

### `alhambra_accounting`

- The package is Flutter-independent and product-neutral. Its README identifies the domain boundary as scoped persistence records, chart-of-accounts validation, financial-period lifecycle, exact-money journal and immutable ledger posting contracts, versioned serialization/fingerprints, source idempotency, audit and outbox records.
- It deliberately excludes Flutter, Riverpod, database, platform, POS, Commerce and product-application dependencies.
- The README requires durable implementations to commit posting, idempotency, immutable audit and outbox atomically, enforce tenant/legal-entity/company scope, CoA uniqueness/hierarchy and period overlap, and make close/reopen plus audit evidence transactional.
- Importantly, the README also states that the combined master-data unit-of-work is currently a contract only: a complete durable CoA/period CRUD adapter is not yet claimed. Existing local period snapshot storage does not satisfy that contract.
- It explicitly preserves `ky_accounting` compatibility exports and transitional close workflow DTOs until persistence schemas and all consumers can be migrated.

### `ky_accounting_sqlite`

- The package has a small adapter surface and three tests, including exact posting and master-data schema tests.
- Its README documents SQLite exact posting with a separate exact table family, transaction-scoped writes, source identity uniqueness, replay/conflict policy, tenant/company scope, and a v1-to-v2 additive master-data schema migration.
- The schema migration adds CoA/period/audit/outbox tables and overlap triggers, but the README explicitly says the full `AccountingMasterDataUnitOfWork` CRUD implementation is not yet exposed. Direct application writes to those tables are prohibited by that contract.
- Its manifest depends on both `alhambra_accounting` and `ky_accounting`. This means the optional adapter is not yet independent of the transitional Flutter/application package. Record this as a boundary debt for a later targeted extraction, after adapter imports and tests are traced.

### `financial_closing`

- The folder contains two standalone Dart applications: `closing_report.dart` and `syirkah.dart`; there is no package manifest or test suite in the folder.
- Both are report/form-oriented Flutter code with PDF/DOCX/export and share/print concerns, not a durable close orchestration boundary.
- `closing_report.dart` models assets, liabilities, equity, income, expenses, profit, zakat and partner shares with `double`. Its controller loads hard-coded sample figures through a delayed callback described as a simulated API call. The inspected controller has no repository, persistence port, authorization, tenant/legal-entity scope, journal-posting operation or close audit transaction.
- The report calculates equity as assets minus liabilities, net profit as income minus expenses and zakat as a fixed 2.5% of net profit. Those are prototype calculations, not a verified accounting policy or universally applicable zakat basis. Do not promote these assumptions into canonical accounting logic.
- `syirkah.dart` is a standalone form for a Syirkah 'Inan report. It collects agreement summary, income/expense lines, partner profit shares, capital-balance narrative, evaluation and signatures. Amounts and percentages use `double`; the shown form initializes blank rows in memory and computes net profit from its own input lists. This is a document/report workflow, not evidence of a governed partnership accounting ledger or a completed period close.
- The two files are suitable only as UI/documentation inspiration after requirements and ownership are confirmed. Do not conflate Syirkah agreement/profit-sharing semantics with generic statutory financial statements or ledger posting.

## Ownership and overlap

| Concern | Canonical/target owner | Legacy overlap and disposition |
|---|---|---|
| CoA, journal and exact ledger contracts | `alhambra_accounting` | `ky_accounting` retains compatibility models/adapters and UI; migrate incrementally with explicit compatibility |
| Posting orchestration | Accounting application service over domain ports | Exact coordinator in `ky_accounting` is transitional application code; preserve behavior/tests while extracting only after host authorization and unit-of-work conformance |
| SQLite ledger persistence | Optional `ky_accounting_sqlite` adapter | Keep optional; resolve dependency on `ky_accounting` in a separate package-boundary milestone |
| Period lifecycle and close evidence | Accounting domain + durable adapter + Accounting application workflow | `ky_accounting` contains transitional snapshots/workflows; canonical master-data CRUD durability is incomplete |
| Financial statements/report governance | Accounting reporting/application capability | `ky_accounting` has typed models/services and report UI; `financial_closing` is not the source of truth |
| Syirkah report form | Optional domain-specific document/workflow composition | `financial_closing/syirkah.dart` is a prototype; preserve as reference only until a separate Syirkah capability contract is approved |

## Consumer, persistence and compatibility evidence limits

- The repository tree and public barrels were inspected. No complete downstream-consumer proof is asserted here. GitHub code-search queries for package imports and selected symbols returned no matches, but the available search index did not provide usable positive coverage; this is **not** evidence of zero consumers.
- The 589-file package surface, package tests, public barrel exports, route/provider/repository composition and README-described snapshot contracts establish substantial internal compatibility obligations.
- The legacy Kaysir local storage import is documented by the package README as unresolved. Do not add a Kaysir dependency or invent a replacement adapter in this audit.
- No deployed database, local installation, external app, release artifact or runtime route inventory was available. Data existence and runtime usage are unknown.
- Before any retirement/move, trace all `package:ky_accounting/` and `package:ky_accounting_sqlite/` imports, app routes/provider overrides, persisted snapshot keys/payloads, local database schema/readers, export/report consumers, release channels and downstream repositories. Verify backup/restore and migration round trips.

## Recommended next sequence

1. Repair and merge the M1b documentation-governance failure independently; do not hide it by changing the architecture baseline.
2. Add a targeted source-closure report for `ky_accounting` public exports, app routes, provider overrides, storage keys and repository implementations. Split by sub-boundary if needed; the package is too large for a safe wholesale move.
3. Remove the SQLite adapter's dependency on the Flutter/application package only after proving its remaining required legacy model/API surface can be replaced by domain contracts without changing persisted representations. Keep legacy and exact posting table families separate.
4. Complete and test the durable `AccountingMasterDataUnitOfWork` adapter (or a server adapter) with rollback, restart, concurrency, scope and outbox conformance before moving period-close persistence.
5. Map legacy close/report models to typed Accounting read models and governed period-close commands. Do not copy the standalone hard-coded formulas or sample data.
6. Decide whether Syirkah reporting deserves its own optional domain capability only after partnership agreement, capital account, profit allocation, approval and evidence semantics are specified.

## Validation and non-goals

- This milestone is documentation-only; no source code, manifest, database schema, migration, API or architecture baseline was changed.
- Evidence was read from repository source and package documentation at the stated main revision. No local Flutter/Dart tests were run by this documentation-only change.
- No claim is made that external consumers or deployed data do not exist.
- No PSAK edition, reporting regime or zakat policy is asserted by this audit. Standards/version support requires a separate requirements and policy-mapping review with versioned source evidence.
