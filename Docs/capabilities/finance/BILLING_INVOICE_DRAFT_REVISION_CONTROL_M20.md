# Billing Invoice Draft Revision Control — M20

**Status:** Additive draft lifecycle capability; drafts remain unissued.
**Base:** M19 merge commit `7b4fb7922ea57344ff143d6cf6f474d4e9fd1a92`.

## Decision

M20 introduces explicit optimistic-concurrency revision semantics for invoice
draft changes. M19 creates revision 1 and supports idempotent create-or-replay;
M20 adds a separate revise operation. A caller must supply the expected current
revision and a stable actor identity from trusted BillingScope. A stale writer
fails with a typed conflict and cannot overwrite a newer draft.

Each accepted revision preserves a complete immutable draft snapshot. The
existing `billing_drafts` row remains the current-head projection; revision
history is append-only and scoped by tenant, legal entity and draft ID.

## Invariants

1. Draft identity is immutable and scoped by tenant + legal entity.
2. The billable-source snapshot and its exact source revision are immutable
   across draft revisions. Source refresh is a distinct future operation.
3. Draft terms may change only through an authorized revise use case.
4. Revision numbers are contiguous and monotonically increase by one.
5. Compare-and-swap requires the caller's expected revision to equal the
   persisted head revision; stale updates fail without partial writes.
6. Every accepted revision stores its complete versioned snapshot, actor and
   UTC timestamp in the same host transaction as the head update.
7. Revision history cannot be updated or deleted by ordinary application SQL.
8. Repeating a request with a stale expected revision does not silently replay
   or overwrite; callers read the current revision before deciding whether to
   retry.
9. Draft revision does not issue an invoice, reserve a legal number, calculate
   pricing/tax/FX, mutate Commerce, create AR, post GL or execute payment.
10. Approval, tax refresh, source replacement, issue conversion and cancellation
    remain separate lifecycle transitions.

## Persistence

Schema v3 adds `billing_draft_revisions`, keyed by tenant, legal entity,
draft ID and revision. Existing v2 drafts are backfilled as revision 1 using
their current payload and timestamps. Append-only triggers protect history.
The existing draft head row is updated with a revision compare-and-swap inside
the same host-owned transaction. The migrator never opens/closes the database
or changes SQLite's global `user_version`.

## Validation

Tests must cover v2-to-v3 migration/backfill, immutable revision history,
successful revision increment, stale expected-revision conflict, scope
mismatch, source-evidence immutability, atomic rollback, and concurrent
compare-and-swap behavior. CI is the validation gate; do not claim local Dart
or Flutter execution unless actually run.
