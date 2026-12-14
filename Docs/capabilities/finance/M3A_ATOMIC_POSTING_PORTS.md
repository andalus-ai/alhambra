# M3-A Atomic Accounting Posting Ports

**Status:** Implemented persistence-port contract; no production database adapter is claimed.
**Scope:** `ky_accounting` journal posting integration.
**Code:** `accounting/accounting_core/ports/accounting_posting_transaction.dart`

## Purpose

Define the minimum atomic persistence boundary required before accounting posting can be considered production-safe. The port is deliberately independent of Flutter widgets and database vendors.

## Transaction contents

A successful posting transaction must commit all of the following together:

1. Immutable posted journal/ledger header and lines.
2. Unique source idempotency record.
3. Immutable audit evidence identifying actor, action and source.
4. Durable outbox event, dispatchable only after commit.

If any write fails, the entire transaction rolls back. No repository may report posting success before commit.

## Source idempotency identity

Uniqueness is scoped by the tuple: tenant ID, company/legal-entity ID, source system, source type, source document/event ID, and source event version.

A source event version is explicit. A later legitimate source revision may post as a distinct version only when the source integration policy permits it.

## Replay behavior required of the application service

Within the transaction, the application service must first look up the source identity:

- No existing record: validate, write posting + idempotency + audit + outbox, then commit.
- Existing record with the same canonical content fingerprint: return the existing posting as an idempotent replay; do not emit another posting audit/outbox event unless a separately modeled replay audit is required.
- Existing record with a different fingerprint: reject as conflicting idempotency-key reuse. Never overwrite the original posting.

The fingerprint must be computed from a canonical representation of all posting-relevant fields, including company scope, date, currency/amount representation, accounts, dimensions, source identity and policy version. It must not be based on non-canonical map iteration order or display labels alone.

## Adapter obligations

A production adapter must provide database-enforced unique constraints for source identity and posting IDs; a transaction with rollback across ledger, idempotency, audit and outbox writes; isolation/locking that prevents two concurrent requests from both creating a posting for one source identity; read-after-write consistency for replay lookup; immutable posted-ledger behavior; durable outbox polling/claiming with lease expiry, bounded retry and dead-letter handling; tenant/company predicates on every read and write; and a migration/versioning strategy.

## Suggested relational constraint

An adapter may choose different physical names, but should enforce an equivalent unique key:

```sql
UNIQUE (
  tenant_id,
  company_id,
  source_system,
  source_type,
  source_id,
  source_event_version
)
```

Ledger lines should have a foreign key to their immutable posting header. Audit and outbox rows should carry tenant/company scope and stable event IDs. Outbox event IDs must be unique.

## Explicit non-goals

- This port is not itself a database implementation.
- The current `LocalPostedLedgerRepository` snapshot/preference implementation does not satisfy this contract: it persists asynchronously and cannot atomically coordinate ledger, idempotency, audit and outbox records.
- Existing `double` amount models are not made exact by this port. Exact Money integration and canonical fingerprint serialization remain prerequisites for enabling production posting.
- No concurrency, rollback, durability or tenant-isolation claim is made until a real adapter passes adapter conformance and integration tests.

## Required adapter conformance tests

1. Commit all posting records together on success.
2. Inject failure after each write and prove complete rollback.
3. Submit the same source identity and same fingerprint sequentially; return one posting.
4. Submit the same source identity with a different fingerprint; reject without mutation.
5. Race concurrent requests for one source identity; exactly one posting commits.
6. Verify outbox rows are not visible before commit and are recoverable after process restart.
7. Verify tenant/company isolation for lookup, insert, audit and outbox operations.
8. Verify posted ledger rows cannot be updated or deleted through normal repository APIs.
