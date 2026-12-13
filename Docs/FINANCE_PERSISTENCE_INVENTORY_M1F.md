# Finance persistence record inventory and compatibility audit M1-F

## Scope and evidence boundary

This is a source-backed inventory of the manual journal, posted-ledger and approval-queue records inspected in Alhambra main after M1-E. It is intentionally narrower than a repository-wide storage inventory. The external `package:kaysir/services/local_database/local_storage_service.dart` implementation is not present in this repository, and its backend, encryption, transaction, backup, restore and key-derivation guarantees remain unknown.

This audit distinguishes:
- **Confirmed serializer:** a model has explicit `toJson`/`fromJson` code and its fields can be recorded.
- **Confirmed local adapter wiring:** a Riverpod provider constructs a LocalDB-backed preference snapshot adapter.
- **Unverified durable storage:** the adapter calls a host package, but the host implementation and runtime data are not available here.
- **Unknown consumers:** a bounded source inspection is not a complete import/call graph. Do not infer that no other consumers exist.

No production posting behavior, encryption key, persisted record or migration is changed by this milestone.

## Record inventory

The synchronized machine-readable inventory is `Docs/FINANCE_PERSISTENCE_INVENTORY_M1F.json`.

| Record stream | Serializer / shape | Storage evidence | Scope / migration status |
|---|---|---|---|
| Journal draft | `JournalDraft` and `JournalLineDraft`; amount is JSON number backed by Dart `double`; enum names are strings | Embedded inside approval snapshot in inspected provider path; other persistence unknown | No tenant, legal-entity or currency field in the inspected draft. No schema version at model level. |
| Posted ledger | `LedgerPosting` and `LedgerPostingLine`; amount is JSON number backed by Dart `double`; source/side enum names are strings | Snapshot key `accounting.posted_ledger.snapshot.v1`; wrapper writes `schemaVersion: 1`; LocalDB host semantics unknown | No tenant/legal-entity/currency scope in posting or repository API. Reader does not validate or dispatch on schemaVersion. |
| Journal approval queue | `JournalApprovalRequest`, nested draft and audit events; status/action enum names are strings | Snapshot key `accounting.journal_approval.snapshot.v1`; wrapper writes `schemaVersion: 1`; provider seeds sample requests; LocalDB host semantics unknown | No tenant/legal-entity scope. Reader does not validate or dispatch on schemaVersion. Audit is embedded in mutable queue snapshots. |
| Legacy/manual ledger rows | `LedgerTransaction` in a dummy-backed Riverpod list; amount is double | In-memory provider initialized from `trx_dummy`; no durable adapter established by inspected provider | Demo/manual rows are merged into `combinedLedgerProvider`; not authoritative posted GL. |

## Important compatibility findings

### 1. Enum decoding silently maps unknown values to valid financial meanings

The journal and ledger model decoders default unknown or null `JournalSide` values to debit. Unknown `JournalSource` values default to manual adjustment. The approval model similarly uses fallback values for lifecycle enums.

This is unsafe for forward/backward compatibility: an unsupported historical value can be interpreted as a different valid financial event rather than rejected or quarantined. Before a schema migration, introduce strict version-aware decoding or an explicit quarantine result; do not silently reinterpret old records.

### 2. Schema version is written but not enforced

Both snapshot wrappers serialize `schemaVersion: 1`. Their `fromJson` factories read the record arrays but do not inspect the schema version. Unsupported future versions can therefore be parsed as if they were the current shape, while malformed entries may be skipped or fail hydration without a surfaced recovery state.

A future reader must validate the version, preserve the original payload, and expose unsupported/corrupt data as a recoverable error. Never turn a failed ledger hydration into a valid empty ledger.

### 3. Posting and approval remain separate writes

The manual journal UI constructs a posting in memory, appends it to the posted-ledger repository, marks the approval request posted, and displays success. The ledger append and approval replacement each queue separate asynchronous snapshot writes. The UI does not await either write or receive a durable commit receipt.

Consequently, the current flow does not prove atomicity between ledger, approval, audit and outbox. A later implementation must route all production posting through one awaited host-injected coordinator and return success only after durable commit.

### 4. Host persistence and encryption remain unverified

Both LocalDB snapshot-store constructors default `encryptionPassword` to `your-secure-password`, and the default Riverpod providers instantiate those stores without injecting a host-managed secret. The imported LocalDB service implementation is external to this source tree. Do not rotate the key or change the storage initialization path until deployed data, derivation, backup and recovery behavior are inspected and a tested re-key procedure exists.

### 5. Tenant/legal-entity isolation is absent from inspected record contracts

The inspected journal draft, posting, approval request and repository APIs carry no explicit tenant or legal-entity identity. The preference keys are global constants. A host boundary may add scope elsewhere, but that was not established in this bounded trace. Do not use these adapters as authoritative multi-tenant financial storage.

## Consumer trace and confidence

Confirmed within the inspected source path:
1. `postedLedgerRepositoryProvider` creates `LocalPostedLedgerRepository` with the default LocalDB snapshot store.
2. `postedLedgerProvider` consumes the repository and hydrates it asynchronously.
3. `journalApprovalRepositoryProvider` creates `LocalJournalApprovalRepository`, seeded with `seedJournalApprovals()`.
4. `journalApprovalQueueProvider` creates the notifier; the notifier hydrates asynchronously and replaces the entire approval request list on state changes.
5. `JournalApprovalScreen._postAction` calls the period guard, `LedgerPostingService.post`, `postedLedgerProvider.notifier.addPosting`, then `journalApprovalQueueProvider.notifier.markPosted`; the success message follows immediately.
6. `combinedLedgerProvider` merges the dummy-backed editable `ledgerProvider` rows with posted-ledger projections.

The payable, receivable and period-close services return constructed postings, but this milestone does not claim a complete caller inventory for those methods. Full repository import/call graph, generated code, routes, exports, package consumers and external host consumers remain open until the M1-B evidence workflow completes and its artifact is reviewed.

## Migration and recovery requirements

Before changing any of these records:
1. Obtain the exact LocalDBService source and identify the real storage engine, transaction semantics, encryption algorithm/key derivation, backup/restore path and all deployed key users.
2. Capture immutable golden fixtures from real supported legacy shapes, with sensitive data removed; include enum edge cases, malformed entries and unknown schema versions.
3. Introduce strict schema dispatch and quarantine/recovery behavior while retaining a read-only compatibility path for supported legacy versions.
4. Establish tenant and legal-entity identity from a trusted host scope, partition keys/queries, and prove cross-tenant reads/writes are rejected.
5. Add an awaited posting coordinator with durable idempotency, period concurrency, posting lines, approval transition, append-only audit and outbox in one documented atomic boundary.
6. Test crash/restart, write failure, duplicate retry, concurrent same-source posting, closed-period races, restore and re-key before cutover.
7. Keep the old data intact until verified migration counts, financial totals, reconciliation and rollback are signed off.

Do not infer currency, decimal scale or rounding from locale or display values. Exact Money migration remains blocked until the M1-C/M1-D gates and consumer/storage inventory are complete.

## CI and validation status

- PR #348 is merged; it records the posting lifecycle trace and repairs the dependency scanner Markdown report.
- The associated M1-B dependency-evidence and package-architecture workflow runs were still queued when checked in this milestone. No artifact was available at that check; therefore no repository-wide dependency/persistence graph result is claimed.
- Source inspection only. No local Flutter/Dart analyzer, formatter, unit test, database runtime test, backup/restore test or key-rotation test was run.
- The external LocalDBService implementation and production records remain unavailable for verification.

## Next gate

Complete and review the M1-B generated evidence artifact, locate and inspect the actual host LocalDBService implementation, and finish the posting caller/consumer graph. Only then design the additive persistence port and coordinator implementation. Do not migrate persisted amounts or change default encryption behavior in this milestone.
