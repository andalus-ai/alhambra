# Finance Cash M2C — application orchestration

**Status:** Initial application service and host-owned security ports added.
**Package:** `modules/finance/alhambra_finance_cash_application`

## Responsibility

The application package composes the Cash domain with trusted host context,
authorization and a persistence unit of work. It is not a UI package and does
not own identity-provider, role-management or database implementations.

## Trust and authorization

The host resolves tenant + legal-entity scope and actor identity from an
authenticated principal. Client-provided scope is not trusted. The access
policy receives the resolved execution context, a named permission and the
target account when applicable. Movement authorization is evaluated for every
affected account, including both sides of transfers.

The application layer verifies that the movement actor matches the authenticated
actor, loads account and balance snapshots inside one transaction, and passes
the exact expected revisions to persistence. Persistence remains responsible
for scope predicates, constraints and concurrency enforcement.

## Physical counts

A count is captured against the current balance and account revision in the
same transaction. Only physical drawer and petty-cash account kinds are
accepted. The recorded count is immutable evidence. It does not approve a
variance, mutate a balance, or create an adjustment automatically.

## Composition

The package depends only on `alhambra_finance_cash`. Hosts may inject the
SQLite adapter or another implementation of `CashUnitOfWork`. The clock and
authenticated context provider are injectable for deterministic tests.

## Deferred gates

- Count variance review, approval and rejection workflow.
- Separation of duties and threshold policy.
- Durable outbox leases, retry, dead-letter and delivery acknowledgement.
- POS shift-close and payment settlement evidence adapters.
- Accounting journal mapping and period controls.
- Production host authorization integration tests.
