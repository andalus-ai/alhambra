# Finance Cash M2B — durable SQLite persistence

**Status:** Initial SQLite adapter and persistence tests implemented additively.  
**Domain owner:** `alhambra_finance_cash`  
**Adapter:** `alhambra_finance_cash_sqlite`  
**Storage contract:** `alhambra_data.Database`

## Scope and dependency direction

The Cash domain remains pure Dart and database-independent. The optional adapter
depends inward on Cash contracts and the neutral Alhambra Data database port.
It does not depend on Commerce/POS, Payment, Accounting UI or a product host.
The host owns database lifecycle, encryption, authorization, backup and recovery.

## Durable model

- Scoped account master with unique code per tenant/legal entity and optimistic
  revision.
- Immutable movement envelope plus per-account signed entries. The account
  balance is derived from exact coefficient/scale/currency entries; no floating
  point storage or mutable balance cache is authoritative.
- Opening balance is a distinct first movement, allowed only once before any
  entry exists.
- Transfers persist two entries and advance both account revisions in the same
  database transaction.
- All account kinds reject writes that would create a negative balance by
  default. Bank/clearing overdraft semantics require a future explicit policy.
- Physical count captures expected/count values, currency and account revision.
  Count insert, audit and outbox are atomic.
- Idempotency is scoped to tenant/legal entity. Canonical serialized request
  equality is checked before returning a replay; changed payload reuse conflicts.
- Audit and outbox are appended with the mutation. SQL triggers prevent update
  and delete of immutable evidence tables.

## Atomicity and concurrency

All mutations run through `Database.transaction`. The selected database
implementation must provide a real atomic transaction. The shared pure-Dart
SQLite implementation acquires a write reservation with `BEGIN IMMEDIATE`
and serializes operations on its connection. The adapter additionally checks
expected revisions and unique constraints inside the transaction.

This does not claim distributed locking across independent SQLite files,
processes, replicas or an arbitrary `Database` implementation. A production
host must test the actual connection/process topology and crash/restart
behavior. No success receipt is returned until the transaction callback and
database commit complete.

## Tests added

- Schema creation, repeat migration and newer-schema rejection.
- Account + movement + signed entry + idempotency + audit + outbox atomicity.
- Same-key/same-payload replay and same-key/different-payload conflict.
- Stale account revision rejection.
- Two-account transfer and balance/revision checks.
- Injected outbox failure rolls back every mutation artifact.
- Cash count and immutable evidence persistence.
- Tenant/legal-entity isolation and physical-cash overdraft rejection.
- Account suspension and zero-balance closure rules.

## Explicitly deferred

- Application coordinator and authorization integration.
- Cash-count review/approval and variance disposition.
- Durable outbox delivery leases/retry/dead-letter worker.
- Versioned POS shift-close and settlement evidence mapping.
- Accounting journal mapping and period/close controls.
- Production mobile/server database adapters and host-specific backup/recovery
  qualification.
- Legacy `cash/` and `ky_cashier/` persisted-data migration.

The adapter is a first durable implementation, not evidence that every host
platform or deployment topology is production-qualified.
