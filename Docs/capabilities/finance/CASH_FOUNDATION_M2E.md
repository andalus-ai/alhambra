# Finance Cash Foundation — M2E Approved Variance Adjustment

## Scope

M2E adds the separately authorized command that applies a previously approved
physical cash-count variance. It does not change the responsibility boundary:
Finance Cash owns accountable cash movements and count evidence; POS owns
register and shift workflows; Accounting owns journal posting.

## Command contract

The host supplies trusted tenant/legal-entity scope and actor identity through
the execution-context provider. The command requires the dedicated
`countAdjustmentApply` permission for the count resource.

Inside one unit of work it:

1. Loads the count and latest review event in the authenticated scope.
2. Requires the latest review status to be `approvedForAdjustment`.
3. Derives the exact variance as counted balance minus expected balance.
4. Loads the current cash account and balance/revision; rejects missing,
   inactive, or cross-currency accounts.
5. Creates one immutable adjustment movement:
   - positive variance: increase the account;
   - negative variance: decrease the account;
   - amount is the absolute exact Money variance.
6. Uses a stable count-review source identity and idempotency key.
7. Persists the movement, ledger entry, account revision, audit and outbox
   atomically through the existing transaction port.

## Replay and concurrency

The source identity is scoped by tenant and legal entity and tied to the count
review revision. The stable idempotency key makes an identical retry return the
original movement receipt. A different payload under that key conflicts, and
the adapter rejects a duplicate source identity under a different key.

For a first application, the adapter checks the current account revision and
rejects stale writes. A decrease cannot drive the cash balance below zero.
Retries after a successful commit are replayed before revision validation, so
they do not create a second movement or increment the account revision again.

## Security and accounting

Review approval and adjustment application are separate permissions. A reviewer
does not automatically gain adjustment permission. The host remains responsible
for role assignment, monetary limits, escalation and any additional controls.

The adjustment produces Cash evidence only. It does not create or post an
Accounting journal, and it does not claim that a physical count is a payment
settlement. Accounting integration must consume the durable movement/outbox
through a separately designed adapter.

## Validation gates

- Test positive and negative variance direction and exact amount.
- Test pending/rejected review denial and host authorization denial.
- Test stale account revision, inactive account, currency mismatch and
  insufficient-balance rejection.
- Test same-key replay and duplicate source identity under a different key.
- Test transaction rollback when audit or outbox insertion fails.
- Test tenant/legal-entity isolation and concurrent application attempts.
- Run package formatting, analyzer and tests on Dart 3.12.0 and stable.

The current SQLite test added in M2E covers an approved shortage adjustment,
exact resulting balance, account revision and same-key replay. The full
application policy matrix and populated-v1 migration regression remain
additional validation work.
