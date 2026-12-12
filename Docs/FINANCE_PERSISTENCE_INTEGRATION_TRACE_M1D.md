# Finance persistence and integration trace M1-D

## Scope and evidence boundary

This is a targeted source trace against `main` at `db1ee8a643656caaeb645e2d829422712db55256`. It follows the concrete journal approval and posted-ledger repositories, their local snapshot stores, provider composition, posting service, and monetary JSON models. It does not claim a complete repository-wide graph or production-data inventory. The Finance dependency graph workflow (run 48955006822) was still queued when this audit was prepared, with no artifact available.

No source behavior, persisted record, schema, package dependency, or public API is changed by this milestone.

## Confirmed persistence paths

### Posted ledger

- `PostedLedgerRepository` is an in-memory list contract; `HydratablePostedLedgerRepository` adds explicit async hydrate/persist.
- The default provider constructs `LocalPostedLedgerRepository` backed by `LocalDbPostedLedgerSnapshotStore`.
- The store reads/writes the global preference key `accounting.posted_ledger.snapshot.v1` through `LocalDBService.getPreference/savePreference`.
- Snapshot writes serialize `schemaVersion: 1` and `LedgerPosting.toJson()`. The reader does not validate or branch on schemaVersion.
- The posting snapshot is a whole-list replacement/write, not an append-only journal store or demonstrated database transaction.
- `appendPosting` and `clear` trigger persistence without awaiting it. Write failures are swallowed when chaining the next write; hydration read/decode failures are caught and silently leave the in-memory repository unchanged/empty.
- Snapshot decoding skips non-map entries, while malformed posting objects can make the entire decode fail and be silently ignored. There is no surfaced corruption/recovery state in this repository implementation.

### Journal approval queue

- `JournalApprovalRepository` has in-memory and hydratable variants; the default provider creates `LocalJournalApprovalRepository` with seeded requests and a LocalDB preference snapshot store.
- Its key is `accounting.journal_approval.snapshot.v1`; it also serializes `schemaVersion: 1` without validating it on read.
- The snapshot includes each request's embedded journal draft and auditTrail. The audit trail is persisted as part of a replaceable whole-queue snapshot, not an independently append-only audit record.
- Repository writes are started unawaited from synchronous state changes. Read/decode failures are caught without a user-visible error or quarantine state.
- The LocalDB implementation is imported from `package:kaysir/services/local_database/local_storage_service.dart`, which is not present in the tracked Alhambra tree. Its encryption implementation, key derivation, transaction semantics, backup behavior and actual storage backend are therefore unverified here.

## Material risks and gaps

1. **Hard-coded encryption password default.** Both LocalDB snapshot-store constructors default `encryptionPassword` to `your-secure-password`. The provider call sites use those defaults. This is not an acceptable production secret/key strategy. Do not rotate or replace it blindly: first inspect the host LocalDB implementation and existing deployed data/key derivation, then add required host key injection and a tested re-key/migration path.
2. **No tenant/company scope in these repository contracts or preference keys.** The posted-ledger and approval snapshots are global keys with no company/tenant/workspace context in the shown APIs. This is a blocking isolation concern for multi-company or multi-tenant deployment. The host may impose a broader isolation boundary, but that is not established by this source trace.
3. **Posting and durable storage are separate operations.** `LedgerPostingService.post` validates a draft and returns a newly constructed posting; it does not itself commit a posting, approval transition, idempotency record, audit event, or outbox atomically. The local repository's snapshot append is a later independent operation.
4. **Race and durability semantics are weakly specified.** Whole-snapshot writes can lose updates across multiple repository instances/processes. Fire-and-forget persistence means callers can observe success before durable storage completes. There is no revision/CAS, transactional append, unique source constraint, or durable idempotency boundary in the inspected interfaces.
5. **Silent failure can look like empty/healthy state.** Hydration catches storage and decode exceptions and returns normally; invalid records can be skipped. A production financial ledger must expose unavailable/corrupt states and must never silently substitute an empty ledger.
6. **Schema version is decorative today.** Both snapshots emit version 1 but do not reject unsupported versions or select versioned readers. No migration registry or fixture set is visible in these implementations.
7. **Legacy monetary representation is confirmed in actual snapshot paths.** Journal draft and ledger posting line amounts are Dart `double`, read from JSON `num` and emitted as JSON numbers. The posted-ledger snapshot directly persists this representation. This establishes a concrete compatibility obligation for the M2 exact Money contract.
8. **Approval audit is mutable application state, not authoritative audit evidence.** The request's auditTrail is serialized inside a replaceable request snapshot and can be replaced with the request. It is useful workflow history, but source inspection does not establish tamper-evident or append-only audit guarantees.
9. **Legacy ledger UI remains a parallel in-memory path.** `ledgerProvider` starts with `trx_dummy` and supports direct add/update/delete of `LedgerTransaction`; `combinedLedgerProvider` merges that list with adapted posted-ledger entries. This is a separate UI/demo transaction mechanism, not the canonical posting repository. Do not merge/delete it until all screen and route consumers are traced and migrated.

## Posting controls: confirmed but not yet durable

The approval readiness service checks account posting flags, duplicate journal ID/reference against the supplied posted-ledger iterable, evidence requirements, preparer/reviewer separation, and closed-period records. These are useful domain checks, but the inspected service returns a readiness result and does not itself provide a transaction/lock spanning the check and the subsequent post. Concurrent callers can therefore race unless a stronger host boundary exists elsewhere.

The trace adapter projects posted ledger lines into legacy `LedgerTransaction` read models. It is a read projection, not a second posting authority.

## Safe next sequence

1. Obtain and inspect the host `LocalDBService` source and all call sites/configuration for the encryption password. Establish storage backend, encryption/key derivation, backup/restore and transaction guarantees.
2. Trace every caller of `LedgerPostingService.post`, `appendPosting`, approval `markPosted`, and the legacy `ledgerProvider`; record route/provider/screen consumers and test fixtures.
3. Decide the scope identity contract (tenant + legal entity/company, and optionally workspace) and require it in repository operations and storage keys/queries. Never infer scope from a global singleton.
4. Replace whole-snapshot authoritative posting storage with a host-injected durable append/transaction port: unique source idempotency, posting header/lines, period check under the same transaction, audit/outbox and optimistic/concurrency protection.
5. Make hydration and persistence explicit async result states. Surface unavailable/corrupt/unsupported-schema errors; quarantine invalid snapshots and preserve original bytes for recovery.
6. Add schema-version dispatch and golden legacy fixtures before changing amount encoding. Migrate legacy JSON numbers only under an approved currency/scale/rounding policy; quarantine records without trustworthy currency context.
7. Implement the exact Money/Currency contract from M2-A in a Flutter-independent package only after the dependency graph and host persistence contract are reviewed. Keep adapters for legacy JSON during a versioned migration window.

## Acceptance gates

- M1-B dependency graph artifact reviewed; workflow completion and artifact contents recorded.
- Host LocalDB source and encryption/key management inspected.
- Every posting/repository/provider/legacy-ledger caller and consumer traced.
- Company/tenant scope and transaction boundary approved.
- Legacy JSON fixtures, backup/restore and corruption cases covered by tests.
- Migration is versioned, reversible or has a documented recovery plan, and never silently rounds or drops monetary values.

## Validation and limitations

- Source files listed above were fetched from the repository default branch at the audited commit.
- This is a source-level audit only. No local checkout was available; no formatter, analyzer, unit tests, integration tests or runtime database inspection are claimed.
- The M1-B workflow was queued and had no downloadable artifact at audit time.
