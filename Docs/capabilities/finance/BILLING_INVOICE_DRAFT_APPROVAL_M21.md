# Billing invoice draft approval lifecycle — M21

## Purpose

Define a product-neutral approval lifecycle for one immutable invoice-draft revision. Approval is a Finance governance decision, not invoice issuance.

## State machine

- `draft → submitted`: submit a specific current draft revision.
- `submitted → approved`: an authorized approver accepts that exact revision.
- `submitted → rejected`: an authorized approver rejects that exact revision.
- `submitted → withdrawn`: an authorized submitter withdraws the pending request.

All other transitions are invalid. A rejected, approved or withdrawn request is terminal in this lifecycle. Any later editing/re-submission requires a separately governed new draft revision and a new approval request; this milestone does not silently reopen a decision.

## Invariants

- Every request is bound to tenant, legal entity, draft ID and exact draft revision.
- Submit, decision and withdrawal authorization are distinct host-provided permissions.
- A submitter is not implicitly an approver. Separation-of-duties policy is enforced by the trusted authorizer, not by UI claims.
- The transition compares expected current status and draft revision, appends one immutable event, and updates current status in one host-owned transaction.
- Stable event IDs make retries idempotent. Reuse with different transition content is a conflict.
- Decisions are append-only and include actor, timestamp, from/to state, revision and optional reason.
- Concurrent or stale transitions fail with a typed conflict; no last-write-wins behavior.
- Approval does not issue, number, price, tax, post, settle, pay, or mutate Commerce.
- No automatic approval, invoice issuance, AR/GL posting, source refresh, or external workflow provider is introduced.

## Integration boundary

The application package exposes authorization and transactional store ports only. The host supplies trusted identity, role/policy evaluation, tenant/legal-entity scope, database lifecycle, transaction isolation and clock. A persistence adapter must enforce unique event identity and atomic status/event writes. UI must display the persisted state and must not be treated as an authorization boundary.

## Validation requirements

Adapters must test valid and invalid transitions, wrong scope, stale draft revision, stale status, duplicate event replay, event-ID reuse with changed content, authorization denial, concurrent decisions, immutable history, and transaction rollback when either the event append or status update fails.
