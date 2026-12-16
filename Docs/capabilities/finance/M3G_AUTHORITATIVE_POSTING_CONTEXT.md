# M3-G — Authoritative exact posting context

## Scope

M3-G defines the transaction-bound read contract required before a new exact
ledger posting can be committed. It reuses the existing
`AccountingAccount` and `FinancialPeriodCloseRecord` models. It does not add
another chart-of-accounts or financial-period domain.

## Transaction capability

A persistence transaction may implement
`ExactPostingContextTransaction` in addition to
`ExactAccountingPostingTransaction`. Its account and period lookups must:

- include both trusted tenant and company scope in every query;
- use the same physical database connection and transaction as posting,
  idempotency, audit and outbox writes;
- return authoritative records, not UI state, local preferences or cache data;
- fail on ambiguous period matches instead of selecting an arbitrary period.

The validator checks every distinct line account, active status, direct-posting
eligibility, account currency, and the financial period containing the journal
entry date. Open and explicitly reopened periods are accepted; closed or
missing periods are rejected. Invalid period boundaries fail closed.

## Current adapter status

The existing SQLite exact ledger adapter owns only the exact ledger,
idempotency, audit and outbox tables. It does not own durable company-scoped
chart-of-accounts or financial-period tables. It therefore does **not** claim
the new transaction capability. The authoritative validator rejects that
adapter until a host supplies the required transaction-bound integration.

Do not implement these lookups by reading the legacy in-memory
`AccountingAccount` list or `FinancialPeriodCloseRecord` snapshot outside
the SQLite transaction. Doing so would reintroduce account-disable and
period-close race conditions.

## Next integration gate

A future adapter milestone must bind the existing account and period
repositories to the same SQLite connection (or introduce a documented shared
persistence session), then add conformance tests for tenant/company isolation,
account disablement, currency mismatch, period boundaries, concurrent close
versus posting, and rollback. Production posting remains disabled until those
tests pass.
