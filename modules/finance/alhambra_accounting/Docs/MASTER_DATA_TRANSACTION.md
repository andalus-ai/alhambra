# Accounting master-data transactions (M3-K6)

## Contract boundary

`AccountingMasterDataUnitOfWork` is the only write boundary for neutral CoA
and financial-period master data. It exposes a trusted
`AccountingPersistenceScope` and executes one callback in one durable
transaction. The transaction surface deliberately has no delete operation:
accounts and periods are retained and changed through controlled replacement
and lifecycle transitions.

## Required adapter guarantees

1. **Trusted scope** — every query and write is bound to tenant, legal entity
   and company from the host-authenticated scope. Never derive these values
   from mutable record fields or request payloads.
2. **Account uniqueness** — enforce unique account IDs and canonical account
   codes within the accounting scope. The adapter must document code
   canonicalization and enforce it with a database constraint or equivalent
   serialization, not a preflight read alone.
3. **Hierarchy integrity** — validate parent existence, type compatibility,
   no self-parenting/cycles, and no cross-scope parent references within the
   transaction. Deactivation must not silently orphan active children.
4. **Optimistic concurrency** — create returns revision 1; replace compares
   the caller's expected revision and increments exactly once. A mismatch is
   a conflict, not last-write-wins.
5. **Period uniqueness and overlap** — period keys are unique and inclusive
   date ranges cannot overlap within a legal entity. Concurrent inserts and
   range changes must be serialized or protected by an equivalent exclusion
   constraint.
6. **Atomic period audit** — replace the period and append its immutable
   close/reopen audit event in the same transaction. Reopen events require a
   reason. Audit IDs and idempotency keys are unique within scope.
7. **Atomicity** — if any operation or commit fails, all writes in the callback
   roll back. Never report success before the transaction commits.

## Close and reopen orchestration

The application layer is responsible for authorization, close checklist
readiness, report-package generation and validation of closing-entry evidence.
It must then use one master-data transaction to:

- load the period and its revision;
- verify the expected lifecycle transition;
- replace the period using that revision;
- append the corresponding immutable audit event;
- persist any transactional outbox event required by the host integration.

A close operation must not be implemented as a period write followed by a
separate audit write. Reopen must require a non-empty reason and preserve the
prior close evidence in the audit trail. The master-data transaction does not
itself create or post a closing journal; that belongs to the exact posting
workflow and must be coordinated through an explicit application transaction
strategy.

## Idempotency and retries

The adapter enforces unique audit `idempotencyKey` values in scope. On a
retry, the application must load the existing audit/result and compare the
requested command fingerprint; a reused key with different intent is a
conflict. A duplicate key must never create a second transition.

## Adapter strategy

SQLite and server database implementations can implement this interface
without leaking database handles into the domain package. SQLite must use a
single write transaction and appropriate uniqueness/locking strategy. Server
adapters should use serializable transactions or database-native unique and
exclusion constraints where available.

No concrete durable master-data adapter is claimed by this step. The existing
local financial-period snapshot repository is a compatibility/UI persistence
mechanism, not an implementation of this transaction contract.
