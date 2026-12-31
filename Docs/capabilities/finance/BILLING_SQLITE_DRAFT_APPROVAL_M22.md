# Billing SQLite draft approval persistence — M22

## Scope

M22 supplies the SQLite adapter and schema migration for the M21 application approval contract. It remains an optional adapter over the host's already-open Alhambra Data database.

## Schema v4

- `billing_draft_approval_state` stores one current state per scoped draft, bound to its current draft revision.
- `billing_draft_approval_events` stores immutable transition evidence with scoped event identity, draft revision, from/to status, actor, timestamp and optional reason.
- Composite keys and foreign keys include tenant and legal entity.
- Update/delete triggers protect the approval event history.
- The v3→v4 migration backfills every existing draft as `draft` at its current revision.

## Transaction protocol

1. Verify the supplied actor matches the trusted `BillingScope.actorId`.
2. Look for a prior scoped event ID. Exact retries replay; changed content conflicts.
3. Load the scoped draft head and require the exact requested draft revision.
4. Load the approval head and require the expected status.
5. Validate the permitted transition again at the persistence boundary.
6. Append the event and update the current approval state in one transaction.
7. Read back the committed-in-transaction state and fail closed if it does not match the requested transition.

Any exception rolls back both the event and state mutation. No last-write-wins behavior is intended; concurrent/stale requests must surface as a typed conflict or transaction conflict from the host database.

## Draft revision interaction

When a draft is revised, the SQLite draft store advances the approval head to the new revision and resets its current status to `draft` in the same transaction. Previous approval events remain immutable and continue to identify the revision they governed. This prevents an approval of revision N from being interpreted as approval of revision N+1.

## Explicit non-goals

This adapter does not decide user roles, enforce organizational separation-of-duties rules, auto-approve, issue or number invoices, calculate tax/prices, post AR/GL, execute payment, or dispatch workflow notifications. The host must authorize submit/decision/withdraw operations before invoking the store.

## Validation coverage added

- Event append and exact idempotent replay.
- Event-ID reuse with changed content.
- Stale status rejection without additional history.
- Revision advance resets current approval state while preserving prior events.
- v3→v4 migration backfills existing draft state.

CI and local Dart/Flutter formatting, analysis and test execution must still be checked before merge.
