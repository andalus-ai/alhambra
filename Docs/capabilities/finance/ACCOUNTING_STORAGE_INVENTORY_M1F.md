# Finance Accounting Storage Inventory — M1f

**Status:** read-only source and schema inventory  
**Scope:** ky_accounting, ky_accounting_sqlite, canonical alhambra_accounting contracts, and host-injected snapshot ports.  
**Change policy:** no storage, source, schema, key, manifest or data changes.

## Executive findings

1. Accounting has three persistence families: seven non-ledger application snapshots, a legacy double-based posted-ledger snapshot, and SQLite posting stores (legacy and exact-money).
2. Seven snapshot keys are documented as stable logical migration identifiers. The host owns their physical tenant/legal-entity scoping and legacy Kaysir read/verification. No production host override or data migration is proven by these package files.
3. The legacy posted-ledger snapshot is schema version 1 and serializes LedgerPosting with double amounts. It is not equivalent to the transactional SQLite posting unit of work.
4. The legacy SQLite posting adapter has PRAGMA user_version = 1, stores unscoped posting JSON, and writes idempotency, audit and outbox companion tables. Its package still depends on ky_accounting and imports its legacy models/contracts.
5. The exact-money SQLite adapter is additive and uses a separate exact_accounting_schema marker (version 2), versioned ExactLedgerPosting JSON, tenant/company-scoped posting and companion tables, and a separate transaction callback. It imports the Flutter-independent alhambra_accounting package directly.
6. Exact schema version 2 creates master-data table families, but the canonical Accounting README explicitly says the complete durable AccountingMasterDataUnitOfWork CRUD implementation is not exposed. Schema presence is not usable master-data persistence.
7. Repository tests cover atomic writes, rollback, duplicate source identity and file reopen. Exact tests additionally cover scope lookups, transaction-handle invalidation and legacy table preservation. This audit did not execute tests.

## 1. Package and dependency inventory

| Package | Role | Dependencies / coupling |
|---|---|---|
| modules/finance/ky_accounting | Transitional Flutter/Riverpod application, compatibility exports and legacy workflows | Flutter, Riverpod, alhambra_accounting, ky_money; host-injected snapshot stores |
| modules/finance/ky_accounting_sqlite | Optional SQLite posting persistence | sqlite3, alhambra_accounting and ky_accounting |
| modules/finance/alhambra_accounting | Flutter-independent Accounting domain and persistence contracts | ky_money, crypto; no database or Flutter dependency |

Public composition is split:
- ky_accounting.dart exports legacy and exact models/contracts plus Finance snapshot ports.
- ky_accounting_flutter.dart exports Riverpod storage-provider composition separately.
- ky_accounting_sqlite.dart exports both legacy and exact SQLite unit-of-work implementations.

## 2. Non-ledger application snapshots

The host-injected storage audit documents seven logical keys:

| Logical key | Responsibility |
|---|---|
| accounting.journal_approval.snapshot.v1 | Journal approval application state |
| accounting.policy_profile.snapshot.v1 | Accounting policy profile |
| accounting.bank_statement.snapshot.v1 | Bank statement application snapshot |
| accounting.financial_period_close.snapshot.v1 | Financial-period close application snapshot |
| accounting.financial_report_release_archive.snapshot.v1 | Report release archive |
| accounting.financial_report_release_distribution.snapshot.v1 | Report release distribution state |
| accounting.financial_report_release_signoffs.snapshot.v1 | Report release sign-off state |

FinanceSnapshotStorage is Flutter-independent and exposes scope (tenant ID plus legal-entity ID) and a store. The Riverpod financeSnapshotStorageProvider intentionally throws until the host overrides it. A host implementation must derive scope from trusted authenticated context and bind every store to that scope.

These keys are logical migration identifiers, not proof of physical key layout. The old Kaysir storage implementation/backing store is not included in this package. The host must read and verify legacy payloads before migration. No existing user data is claimed migrated.

## 3. Legacy posted-ledger snapshot

The host-injected PostedLedgerSnapshotStore exposes a scoped read/write map port. Its repository snapshot format is:
- schemaVersion: 1
- postings: [...]
- Each posting stores id, journalId, entryDate, postedAt, reference, description, source and lines.
- Each line stores id, accountId, accountName, side, amount and optional memo.
- amount is a finite positive Dart double; debit/credit totals are accumulated as double.
- Dates are ISO-8601 strings; enum values use enum names and unknown values are rejected.

The repository rejects unsupported versions and malformed records as a whole. It does not silently skip invalid postings. Posted history is append-only at repository API level; appends trigger asynchronous snapshot persistence. This is not a transactional journal + idempotency + audit + outbox contract.

The logical legacy key is accounting.posted_ledger.snapshot.v1. Do not reinterpret double values as exact money or infer currency/scale. Migration requires authoritative currency, rounding and provenance evidence.

## 4. SQLite schema and migration inventory

### 4.1 Legacy posting unit of work

Source: modules/finance/ky_accounting_sqlite/lib/src/sqlite_accounting_posting_unit_of_work.dart

- Uses PRAGMA user_version, schemaVersion = 1.
- Enables foreign keys, WAL and a 5-second busy timeout.
- Initial migration runs under BEGIN IMMEDIATE and creates:
  - accounting_postings: posting_id primary key, posting_json, inserted_at_micros.
  - accounting_posting_idempotency: tenant/company + source identity primary key, fingerprint, posting ID and timestamp.
  - accounting_posting_audit: tenant/company + source identity, actor/action/time/details and posting reference.
  - accounting_posting_outbox: event ID, aggregate ID, type/time/payload.
- The legacy posting row has no tenant/company columns. Audit and outbox foreign keys reference posting ID only. Legacy readOutbox is not tenant/company-scoped.
- Posting JSON uses legacy LedgerPosting / LedgerPostingLine, including double amounts and enum names.
- BEGIN IMMEDIATE wraps posting, idempotency, audit and outbox writes in one callback transaction. Database uniqueness guards the full source identity.

**Boundary risk:** although idempotency identity includes tenant and company, posting rows, audit/outbox relationships and outbox read API do not independently carry/enforce that same composite scope. Do not represent this legacy adapter as having the exact adapter's tenant/company isolation properties.

### 4.2 Exact-money posting unit of work

Source: modules/finance/ky_accounting_sqlite/lib/src/sqlite_exact_accounting_posting_unit_of_work.dart

- Uses a dedicated exact_accounting_schema singleton marker, current version 2; it does not use or change PRAGMA user_version.
- Enables foreign keys, WAL and a 5-second busy timeout.
- Version installation is additive and runs in BEGIN IMMEDIATE; existing legacy posting tables and payloads are not rewritten.
- Exact tables:
  - exact_accounting_postings: posting ID, tenant, company, payload schema version, versioned posting JSON, fingerprint and insert timestamp; unique tenant/company/posting identity.
  - exact_accounting_posting_idempotency: composite source identity, fingerprint, posting ID and recorded timestamp.
  - exact_accounting_posting_audit: scoped audit rows.
  - exact_accounting_posting_outbox: scoped outbox rows with composite posting foreign key.
- BEGIN IMMEDIATE; one active transaction per unit-of-work instance. Handles are invalidated after commit/rollback. Exact outbox reads require tenant and company.
- Exact posting JSON is serialized by ExactLedgerPosting; Money preserves coefficient, scale and currency.

### 4.3 Master-data tables installed by exact schema version 2

The same migration creates:
- accounting_master_accounts: tenant/legal-entity/company scope, account identity/code/canonical code, name/type, parent, active/posting flags, report/cash-flow/tax metadata, currency, optional entity/branch and revision. Composite primary/unique constraints and parent foreign key enforce scoped identity and code uniqueness.
- accounting_master_periods: tenant/legal-entity/company scope, period key, label, inclusive calendar date strings, status and revision. Check constraint enforces start <= end; insert/update triggers reject overlapping ranges within scope.
- accounting_master_period_audit: scoped close/reopen audit, idempotency key and optional report/closing-posting references; update/delete triggers reject mutation.
- accounting_master_outbox: scoped message identity, aggregate/event/time/idempotency/payload with ordering index.

The schema migration does not provide the complete durable master-data transaction API. The canonical package README says the combined master-data unit of work remains a contract and complete CRUD implementation is not exposed. Do not write these tables directly from application/UI code.

## 5. Test evidence present in repository

Legacy adapter tests include atomic commit of posting/idempotency/audit/outbox, rollback after a later write failure, duplicate source identity rejection, and file database close/reopen recovery.

Exact adapter tests additionally include refusing close during active transaction, nested/overlapping transaction rejection, invalidating transaction handles after commit/rollback, tenant/company-scoped replay lookups, rollback of exact posting and companion records, preserving legacy tables/rows during exact schema installation, and exact-money persistence across file close/reopen.

These tests use SQLite in-memory and temporary file databases. They are evidence of test cases authored, not evidence this audit executed them or that production authorization, backups, multi-process recovery or rollout are complete.

## 6. Migration risks and decisions

1. Do not collapse snapshot stores into the ledger adapter. Seven snapshots are application state; posted ledger is authoritative history and needs stronger transactional guarantees.
2. Do not change logical snapshot keys or payload fields during adapter decoupling. Keep legacy decoding in a host-owned compatibility adapter where the old database is accessible.
3. Do not bulk-convert legacy double postings. Currency, scale, rounding, historical provenance and reconciliation must be proven.
4. Do not remove ky_accounting dependency from ky_accounting_sqlite yet. The legacy UOW consumes LedgerPosting, PostingSourceIdentity and transaction interfaces through that package. First define a compatibility-neutral contract and fixture tests against the existing schema.
5. Do not enable exact master-data tables directly. Complete and test neutral AccountingMasterDataUnitOfWork on the same physical SQLite transaction engine first.
6. Do not claim production tenant isolation from provider types alone. Verify each production host override, trusted scope derivation, per-tenant physical mapping and legacy import reconciliation.
7. Do not treat SQLite as a multi-host database. The documented adapter is embedded/single-host; server deployments need a separate adapter with equivalent atomicity and uniqueness semantics.

## 7. Recommended next implementation slices

- **M1g — contract conformance and fixture tests:** freeze legacy schema/payload fixtures, prove upgrade/reopen/rollback behavior, and define a neutral adapter-facing posting contract without changing persisted bytes.
- **M1h — exact master-data unit of work:** implement missing CoA/period transactional CRUD and audit/outbox operations against the existing exact schema, with rollback, revision, scope, overlap and restart tests.
- **M1i — legacy adapter decoupling:** remove the adapter's dependency on the Flutter package only after neutral compatibility DTOs/contracts and serializer round-trip tests exist; preserve legacy schema and JSON unchanged.
- **M1j — host storage composition evidence:** inspect actual host ProviderScope overrides and identify the old Kaysir reader/backing store owner. Do not claim migrated data until reconciliation and restore tests pass.

## Source files inspected

- ky_accounting and ky_accounting_sqlite manifests, READMEs and public barrels.
- Snapshot provider, posted-ledger provider, repository and snapshot serializer.
- Legacy LedgerPosting model and FinanceSnapshotStorage compatibility export.
- Both SQLite unit-of-work implementations and their test files.
- alhambra_accounting manifest and README.
- M1-U host-injected snapshot storage and M3-E exact SQLite ledger documentation.

## Decision

M1f is complete as a read-only inventory. Evidence supports freezing legacy schema/payload compatibility and closing the exact master-data unit-of-work implementation before package dependency inversion. No source, schema, key, dependency or persisted data has been changed.
