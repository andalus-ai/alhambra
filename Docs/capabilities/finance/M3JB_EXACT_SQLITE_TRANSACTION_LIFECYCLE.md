# M3-J-B — exact SQLite transaction lifecycle

## Problem

The exact SQLite unit of work previously relied on SQLite to reject a nested BEGIN IMMEDIATE. Its generic error handler then attempted ROLLBACK, which could roll back the caller's already-active transaction. A transaction object could also escape its callback and continue issuing SQL after commit or rollback, when SQLite would execute those statements in autocommit mode.

## Changes

- Reject nested and overlapping transaction attempts on the same unit-of-work instance before issuing SQL.
- Track the active callback lifetime and invalidate the transaction handle after commit or rollback.
- Reject transaction-handle operations after the callback has ended.
- Refuse to close an owned database while its transaction callback is active.
- Keep rollback handling scoped to the transaction started by this unit of work.
- Add regression tests for nested transaction isolation, escaped handles after commit/rollback, overlapping callbacks, and close-during-transaction behavior.

## Boundaries

- This is a lifecycle guard for one unit-of-work instance. It does not add multi-process locking tests or a host CoA/period repository.
- SQLite's BEGIN IMMEDIATE, uniqueness constraints, and database transaction remain responsible for durable write serialization.
- The exact SQLite adapter still does not implement ExactPostingContextTransaction; production posting remains disabled until host-owned authoritative CoA and financial-period reads share the same database session.

## Validation

Run dart test in modules/finance/ky_accounting_sqlite and the repository Finance package validation workflow. Local Dart/Flutter execution is not available in the implementation environment.
