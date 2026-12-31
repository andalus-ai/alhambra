# Billing M23 — approval reads and pending workflows

## Scope

M23 adds Flutter-independent, read-only contracts for revision-bound approval
status/history and a scoped pending-approval inbox, plus an optional SQLite
reader. It is intentionally separate from submit/decision/withdraw commands.

## Contracts

- `BillingDraftApprovalReadStore` reads one approval head with its immutable
  event history, or lists pending submissions.
- `BillingDraftApprovalQueryService` invokes separate host-owned read
  authorization before calling the read store.
- `BillingPendingApprovalQuery` bounds page size to 1–100.
- `BillingPendingApprovalCursor` carries the last item's timestamp and draft
  ID for keyset pagination.
- Pending inbox rows expose only draft ID, exact revision and submission time;
  they do not expose draft payloads, customer data or monetary details.
- History is returned in deterministic chronological order
  (`occurred_at_micros`, then `event_id`).
- Pending rows are ordered by submission time descending, then draft ID
  ascending. The cursor uses that same ordering.

## SQLite adapter

`BillingSqliteDraftApprovalReader` implements the read port over the
host-injected database and applies tenant + legal-entity predicates to every
query. The inbox joins the current draft head to its approval state on scope,
draft ID and revision, excluding stale or mismatched heads.

No schema migration is required; M22 schema v4 already stores the current
approval state and immutable event history.

## Authorization and security boundary

The host must resolve `BillingScope` from authenticated context and provide
the read authorizer. Read permissions are independent from submit, decision,
withdrawal, invoice issuance and draft-content permissions. A caller must not
infer that inbox visibility grants decision authority.

The SQLite adapter is not an authorization engine. Multi-host deployments
must provide a server database reader with equivalent tenant/legal-entity
isolation and deterministic keyset pagination.

## Non-goals

M23 does not expose draft contents, assign approvers, calculate authorization
eligibility, issue invoices, post AR/GL, calculate tax/pricing, execute
payments, or dispatch notifications. It does not change approval state or
append events.
