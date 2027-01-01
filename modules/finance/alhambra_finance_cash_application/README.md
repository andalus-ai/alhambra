# Alhambra Finance Cash Application

Application orchestration for the product-neutral Finance Cash domain.

## Dependency direction

`alhambra_finance_cash_application` depends on the pure-Dart
`alhambra_finance_cash` contracts only. A host composes its own
`CashUnitOfWork` implementation (for example the optional SQLite adapter),
authenticated execution-context provider, authorization policy and clock.

This package does not depend on POS, Commerce, Payment, Accounting, UI or a
specific database.

## Security boundary

- Tenant and legal-entity scope are resolved from authenticated host context.
  A request payload never establishes its own trusted scope.
- Actor identity is supplied by the authenticated context. Movement actor
  identity must match it.
- Authorization is checked before opening the mutation transaction and is
  evaluated for every affected account.
- The host policy owns role, permission, delegation and separation-of-duty
  semantics. The package does not interpret arbitrary client claims.
- Persistence still enforces tenant/legal-entity predicates and optimistic
  revisions; application authorization is not a replacement for storage
  isolation.

## Application operations

- Create account with explicit actor, reason and server clock timestamp.
- Append a movement after loading scoped accounts and balance revisions inside
  one unit of work. Exact affected-account revisions are passed to persistence.
- Record a physical count against a balance/revision read in the same
  transaction. Only physical drawers and petty-cash funds are countable here.
- Change account lifecycle with an explicit expected revision.
- Review non-zero count variances with independent, terminal approval/rejection.
- Apply an approved variance as a separate immutable adjustment movement.

## Variance review and adjustment

- Review decisions require an independent actor; the counter cannot review
  their own count.
- Approval requires an injected host variance-limit/escalation policy and
  fails closed if absent.
- Review state is revisioned and append-only in the persistence adapter.
- Approval alone never changes a balance or posts an accounting journal.
- The adjustment command re-reads the approved review and current account
  balance/revision inside one unit of work.
- A positive variance creates an increase; a negative variance creates a
  decrease. Exact Money arithmetic is used, and a shortage cannot overdraw
  the account.
- Stable source and idempotency identities prevent a count review from being
  applied twice. The storage adapter atomically persists the movement, ledger
  entry, account revision, audit and outbox records.
- Hosts separately authorize the adjustment permission. Review approval does
  not imply permission to apply the adjustment.

## Deliberate limits

This package does not dispatch or retry the outbox, map POS shift-close or
payment settlement workflows, or create Accounting journals. Those remain
separate host integrations and capability boundaries.
