# Finance Cash M2D — variance review and disposition

**Status:** Implemented as a draft for review.
**Scope:** Domain review contracts, application orchestration and durable SQLite review history.

## Lifecycle

A recorded physical count with a non-zero variance creates an immutable `pending` review event in the same database transaction as the count, audit record and outbox event. Zero-variance counts do not create a review case.

An independent reviewer may append exactly one terminal disposition:

- `approvedForAdjustment`: approval to initiate a separate, explicitly authorized adjustment command.
- `rejected`: variance is rejected and remains recorded as evidence.

The counter cannot approve or reject their own count. The application service requires a host authorization decision for the requested action. Approval additionally requires a configured `CashVarianceApprovalPolicy`; it fails closed when no approval-limit/escalation policy is configured. The host policy owns amount limits and escalation bands.

## Concurrency and audit

Review events are append-only and revisioned. A decision must reference the current review revision; stale or duplicate decisions conflict. Each decision, audit record and outbox event commits in the same unit of work. Schema v2 backfills pending review events for existing non-zero counts during migration from v1.

## Accounting boundary

Approval does not post a movement, change a balance, or create a journal. A separate adjustment command must revalidate the current account revision, authorization, reason, idempotency and source evidence. Accounting mapping remains a separate integration gate.

## Remaining validation

- CI format/analyzer/test results are required before merge.
- Production host implementations of access policy and variance approval limits require integration tests.
- Migration tests must cover v1 databases containing both zero and non-zero historical counts.
