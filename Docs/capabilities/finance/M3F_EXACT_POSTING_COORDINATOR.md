# M3-F — Exact posting application coordinator

## Purpose

M3-F adds the application orchestration layer over the exact ledger and SQLite unit-of-work contracts. It is additive; the legacy `JournalDraft`, `LedgerPosting` and `PostingCoordinator` APIs remain unchanged.

## Command flow

1. Validate the command envelope and required IDs.
2. Authorize the actor against trusted tenant/company context before reading an existing posting.
3. Begin one exact unit-of-work transaction.
4. Look up idempotency by the full `PostingSourceIdentity`.
5. If an identity exists with a different exact posting fingerprint, reject as an idempotency conflict.
6. If the fingerprint matches, return the original immutable posting. Do not create new audit/outbox events or re-run mutable period validation for a committed replay.
7. For a new source, run the transaction-bound context validator.
8. The validator must verify company/account ownership, account active/postable state, currency compatibility and the authoritative accounting period using the same transaction/snapshot as the subsequent writes. Fail closed if that guarantee is unavailable.
9. Persist exact posting, idempotency evidence, audit and outbox in the same transaction.

## Security and tenancy

- Tenant and company are carried by `PostingSourceIdentity`; callers must derive them from authenticated server context, not client-supplied body fields.
- Authorization runs before replay lookup so an unauthorized caller cannot use idempotency to retrieve a prior posting.
- Actor identity is mandatory for immutable audit evidence.
- Do not trust a client-supplied account list or period status as authoritative.
- A validator that reads accounts/periods outside the posting transaction does not meet this contract.

## Replay and failure semantics

- Same source identity + same canonical exact payload fingerprint returns the original posting ID and payload.
- Same source identity + changed fingerprint returns a typed conflict and performs no writes.
- Missing posting for an existing idempotency record is treated as corrupt persistence state.
- A failure in any write causes the unit of work to roll back posting, idempotency, audit and outbox together.
- The exact fingerprint intentionally excludes generated posting ID and posted timestamp, while preserving journal business data and line order.

## Production gate

The coordinator is application orchestration, not a standalone authorization or period repository. Production activation requires a real authorization implementation and a transaction-bound account/period validator backed by authoritative persistence. The SQLite adapter currently persists ledger data only; it does not own the chart of accounts or financial-period tables. Until such a validator is integrated, the coordinator must reject new posting commands rather than use stale in-memory state.
