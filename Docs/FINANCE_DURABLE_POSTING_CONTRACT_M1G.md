# Durable Finance posting contract M1-G

## Status and scope

This document defines the storage-independent contract required before Alhambra Finance can claim that a journal, payable, receivable or period-close entry is posted. It is an architecture specification, not an implementation and not evidence that the current LocalDB adapter is transactional.

The host LocalDB implementation imported by `ky_accounting` is not present in the Alhambra repository and could not be located in the accessible Andalus repositories. Its transaction, encryption, backup, restore and concurrency guarantees remain unknown. The contract below therefore does not select SQLite, PostgreSQL, an ORM, a cloud service or a particular outbox technology.

No current preference snapshot, encryption key or financial record is changed by this milestone.

## Current caller boundary

| Producer / caller | Current behavior | Required transition |
|---|---|---|
| Manual journal approval screen | Checks period guard, calls `LedgerPostingService.post`, appends to posted-ledger provider, then marks approval posted | Submit one command to the coordinator; await a committed receipt before showing success or transitioning UI state |
| Payable bill posting | `PayablePostingService.postBill` constructs a posting from a bill | Build a stable source identity and submit the posting command |
| Payable payment posting | `PayablePostingService.postPayment` constructs a posting from bill/payment | Idempotency identity must bind the bill and payment, not a newly generated posting UUID |
| Receivable payment posting | `ReceivablePaymentPostingService.postPayment` constructs a posting from invoice/payment | Build stable source identity and submit the posting command |
| Period-closing entry | Checks supplied close records and existing postings, then constructs a posting | Recheck period state and uniqueness inside the same durable commit boundary |
| Reversal workflow | Creates a reversal approval request; it does not itself commit a reversal | Preserve original posting/request linkage; reversal still follows approval and coordinator commit |

The listed paths are confirmed from source inspection. This is not a complete inventory of all repository, plugin or external host consumers; the Finance dependency graph workflow is still queued and has not produced an artifact.

## Core contract

### Command

A production posting command must carry:

- `commandId`: unique request identity for tracing.
- `idempotencyKey`: stable identity for the business source event; identical retries must resolve to the same posting receipt.
- `tenantId` and `legalEntityId`: trusted scope from the host execution context, never inferred from UI fields.
- `sourceType`, `sourceId`, and optional `sourceRevision`: provenance for manual journal, payable bill/payment, receivable payment, period close or reversal.
- `journalDraft`: immutable, validated draft snapshot including its currency and exact amount representation once the Money migration is approved.
- `actor` and approval context: authenticated actor identity, preparer/reviewer roles, approval request identity and evidence references.
- `expectedPeriodRevision` or equivalent concurrency token where the host period-close model supports it.
- `correlationId` and `causationId` for traceability.

The command must not accept a caller-provided tenant identity as authority. The host derives/validates scope and binds it to the transaction.

### Receipt

A successful result must be an immutable `PostingCommitReceipt` containing:

- stable posting ID and journal ID;
- tenant and legal-entity scope;
- source identity and idempotency key;
- committed ledger revision / transaction reference;
- approval transition reference, when approval is required;
- audit event ID;
- outbox event ID(s), or an explicit durable publication record;
- commit timestamp and schema/version metadata.

The coordinator returns this receipt only after the durable commit is acknowledged by the selected persistence adapter. A generated in-memory `LedgerPosting` is not a receipt.

### Failure result

Failures must be typed and distinguish at least:

- validation failure;
- approval not eligible / maker-checker violation;
- period closed or period revision conflict;
- duplicate idempotency key with a conflicting payload;
- tenant or legal-entity scope violation;
- persistence unavailable / transaction aborted;
- outbox enqueue failure when the outbox is part of the transaction;
- unsupported schema or corrupt legacy data.

On an aborted transaction, no approval may be marked posted and no success event may be emitted. A retry with the same idempotency key must be safe.

## Atomicity boundary

The adapter must provide one transaction or an equivalently proven atomic commit boundary for:

1. revalidating tenant/legal-entity scope and actor authorization;
2. checking the source idempotency key under a unique constraint;
3. rechecking approval eligibility and maker-checker separation;
4. rechecking period-open state under a lock, serializable transaction or enforceable revision constraint;
5. writing immutable posting header and lines;
6. transitioning the approval request to posted, if applicable;
7. appending an immutable audit event;
8. writing outbox event(s) for downstream consumers;
9. recording the idempotency result / receipt.

If the host persistence system cannot atomically include these records, it must expose a documented alternative with crash recovery, deduplication and reconciliation guarantees. A sequence of independent preference writes is not equivalent.

## Proposed ports (conceptual, not committed API)

The implementation should keep Finance domain logic independent of Flutter and the storage engine. The following conceptual responsibilities should be separate:

- `PostingCoordinator`: application boundary; accepts a command and returns a receipt or typed failure.
- `PostingTransactionPort`: executes the commit boundary with explicit tenant/legal-entity scope.
- `PostingRepository`: append-only posting write and authoritative read APIs.
- `ApprovalTransitionPort`: conditional transition by expected request revision/state.
- `FinancialPeriodGuardPort`: transaction-time period validation/locking.
- `AuditAppendPort`: append-only audit write.
- `OutboxAppendPort`: durable event enqueue in the same commit boundary.
- `IdempotencyRepository`: unique source-key claim and receipt replay.

These are responsibilities, not a directive to create eight public packages or duplicate the existing Alhambra plugin manager. The first implementation may expose one host-injected transaction adapter with internal collaborators. Keep public API surface minimal and add abstractions only where a real independent boundary exists.

## Idempotency rules

- The key is derived from stable business identity, for example source type + tenant + legal entity + source ID + source revision/action. It must not be derived from the random posting UUID.
- Same key + same canonical command returns the original receipt without another ledger movement, approval event, audit posting event or outbox event.
- Same key + different canonical command returns a conflict; it must never overwrite the first posting.
- A retry after an unknown client timeout must query/replay the stored receipt.
- A reversal has its own idempotency key and explicit original-posting lineage; it is not a mutation or deletion of the original posting.

## Tenant, entity and period isolation

- Tenant and legal entity are mandatory on every authoritative posting, approval, idempotency, audit and outbox record.
- Every repository query must require a trusted scope object; no unscoped list-all method is permitted for production use.
- Enforce isolation at the persistence boundary (e.g. scoped keys plus constraints/row-level policy), not merely by filtering in a widget.
- Period validation must happen within the posting transaction. The existing screen-level guard is advisory UX only and cannot prevent a concurrent close/post race.
- A period close must serialize against postings for the affected tenant, legal entity and period.

## Read models and compatibility

- The current preference snapshots remain legacy/demo adapters; they must not be silently promoted to authoritative multi-tenant GL storage.
- Keep `LedgerTransaction` demo/manual rows distinct from immutable posted-ledger entries and financial statements.
- Version readers explicitly; reject or quarantine unknown schema versions and enum values. Never reinterpret an unknown side as debit or unknown source as manual adjustment.
- Preserve raw legacy payloads and provide migration/recovery reporting. Do not migrate doubles until exact currency, scale and rounding rules are established.
- Avoid silent fallback to an empty ledger when hydration fails. Expose storage unavailable, unsupported version and corrupt-record states to the host UI/operations layer.

## Required verification before production cutover

| Scenario | Required assertion |
|---|---|
| Persistence failure before commit | No posted status, audit success or outbox event; caller receives failure |
| Duplicate retry, same payload | Same receipt; exactly one posting and one logical set of events |
| Duplicate key, changed payload | Conflict; original posting unchanged |
| Two concurrent commands for same source | At most one committed posting |
| Two concurrent postings against period close | One operation wins according to transaction ordering; no closed-period posting |
| Tenant A reads/writes Tenant B scope | Denied at persistence boundary |
| Crash after commit, before HTTP/UI response | Retry returns committed receipt |
| Outbox consumer retries | Consumer deduplicates by stable event ID; no duplicate financial movement |
| Approval write / audit / outbox failure | Entire commit aborts or follows a documented recoverable atomic protocol |
| Reversal | Original remains immutable; reversal references original and is independently approved/posted |
| Backup restore | Ledger, approval, audit, idempotency and outbox remain consistent |
| Legacy snapshot malformed/unknown version | Quarantined and surfaced; never hydrated as a valid empty ledger |

The test suite must include deterministic clocks/IDs, transaction failure injection, concurrent writers and restart/recovery tests against the actual host adapter. In-memory fake adapters are useful for domain tests but cannot prove production transaction guarantees.

## Rollout sequence and gates

1. Complete M1-B repository dependency evidence and review the generated artifact; current run was queued with no artifact at the time of this audit.
2. Locate and inspect the actual host LocalDBService source and deployed initialization/key-management contract. This remains unavailable in the accessible repositories.
3. Identify every production caller and external consumer of posting factories, repository providers and approval transitions.
4. Agree the host scope provider and tenant/legal-entity authority contract.
5. Implement an additive coordinator and adapter behind explicit provider injection; keep the current demo/local path labeled non-production.
6. Add idempotency, transaction, period-race, audit/outbox and recovery tests against the real adapter.
7. Migrate existing data only after golden fixtures, reconciliation, backup/restore and rollback have been verified.
8. Cut over one posting source at a time; remove old write paths only after all consumers have migrated.

## Explicit non-goals

- No choice of database engine.
- No replacement or re-keying of LocalDB encryption.
- No Money/double migration.
- No broad rewrite of AR/AP, period closing or approval UI.
- No new plugin manager or mandatory Finance dependency for non-Finance Alhambra products.

## Validation

This milestone is architecture documentation based on source inspection. No Dart/Flutter code, generated API, runtime adapter, database transaction, encryption, concurrency, backup/restore or migration test is implemented or claimed.
