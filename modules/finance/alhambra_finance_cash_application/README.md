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

## Variance review\n\n- Review decisions require an independent actor; the counter cannot review their own count.\n- Approval requires an injected host variance-limit/escalation policy and fails closed if absent.\n- Review state is revisioned and append-only in the persistence adapter.\n- Approval authorizes a separate adjustment command only; it never changes balances.\n\n## Deliberate limits

This tranche does not implement cash-count review/approval, variance posting,
outbox dispatch/retry, POS shift-close mapping, payment settlement mapping,
Accounting journals, or legacy data migration. A recorded count is immutable
evidence, not an approved adjustment. Variance must never mutate the balance
automatically. Those are separate workflow and integration gates.
