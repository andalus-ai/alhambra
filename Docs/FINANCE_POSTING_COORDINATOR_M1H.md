# Finance posting coordinator contract implementation M1-H

## Scope

M1-H adds the first application-layer API for routing journal posting proposals through one host-injected transaction boundary. It is additive: existing UI and snapshot repositories are not wired to this coordinator because they do not yet supply trusted tenant/legal-entity identity or a proven atomic storage adapter.

## Reuse and ownership

- Reuses the existing JournalDraft and JournalSource model as the proposal payload; it does not create a second journal model.
- Adds a narrow application contract in ky_accounting under accounting_core/services.
- Leaves ledger persistence, approval repositories, period guards, audit, outbox, authorization and tenant resolution with the trusted host transaction adapter.
- Does not add a plugin manager, database dependency, or Finance dependency to POS, Commerce or Project.

## Contract added

- PostingCommand carries command/idempotency identity, canonical payload fingerprint, tenant and legal-entity scope, actor, source identity/revision/action, draft, optional approval/period revision, and correlation lineage.
- PostingCommitReceipt is immutable commit evidence with posting/journal IDs, scope, idempotency/fingerprint, ledger revision, audit ID, outbox event IDs and commit time.
- PostingCommitResult distinguishes committed receipts from typed safe rejections.
- PostingTransactionPort.commitAtomically is the only persistence boundary. Its adapter contract requires atomic scope/authorization/approval/period checks, ledger writes, idempotency, immutable audit and outbox enqueue.
- DefaultPostingCoordinator rejects incomplete command envelopes before delegating exactly once.

## Important limits

This is not a production persistence implementation. The coordinator cannot prove or supply atomicity, authorization, period locking, idempotency storage, audit durability, outbox delivery, encryption, backup or restore. Those guarantees belong to the injected host adapter and must be demonstrated against its actual database/runtime.

The existing JournalApprovalScreen still uses the legacy in-memory + snapshot path. It is intentionally not switched over until a trusted host context and a transaction adapter exist. Do not report existing approval posting as durably committed.

The command payloadFingerprint must be produced by trusted application code from a canonical, versioned encoding. The legacy JournalDraft still contains double amounts; this API does not make those amounts authoritative or solve the M2 exact-Money migration.

## Tests

The added coordinator tests verify missing tenant scope is rejected before adapter invocation, valid commands are delegated exactly once, and typed adapter rejections are preserved. The recording adapter is a unit-test double only; it does not establish database durability or concurrency correctness.

## Next gates

1. Define trusted host scope/actor resolution and canonical payload fingerprint after exact-money/versioned payload decisions.
2. Implement a transaction adapter against the actual host database with uniqueness and transaction semantics.
3. Add adapter-level concurrent duplicate, same-key/different-payload, closed-period race, crash/retry, approval/audit/outbox rollback, tenant isolation and restore tests.
4. Migrate manual journal posting through the coordinator only after those gates pass; then migrate AP, AR, period close and reversal factories.