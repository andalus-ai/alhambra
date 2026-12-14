# Finance posting adapter conformance fixture M1-I

## Purpose

M1-I adds executable behavioral examples for host implementations of PostingTransactionPort. The repository does not contain the source for the LocalDBService used by the legacy Finance adapters, so this milestone does not claim to implement production persistence.

## Scenarios exercised

- 24 concurrent identical submissions resolve to one receipt and one commit within the test adapter.
- Reusing a tenant/legal-entity-scoped idempotency key with a different payload fingerprint is rejected.
- The same idempotency key is independently scoped across tenants and legal entities.
- A stale financial-period revision is rejected without a commit receipt.
- A simulated pre-commit persistence abort leaves no idempotency receipt; a retry can then commit.

## Test adapter limitations

`ReferencePostingTransactionPort` is under the test tree only. It is a deterministic in-memory reference fixture, not an application adapter. Its single-isolate map does not prove database uniqueness, multi-process concurrency, crash recovery, rollback of actual ledger/approval/audit/outbox writes, encryption, backup or restore. Its period revision is a test seam, not a lock.

The tests intentionally do not validate authoritative journal arithmetic because the current `JournalDraft` still stores amounts as `double` and accepts an empty line list. Those remain separate validation and exact-Money migration gates.

## Host adapter acceptance gate

A real host adapter must run equivalent tests against the actual database and verify unique constraints and transaction isolation under concurrent workers/processes. It must atomically persist ledger header/lines, approval transition, immutable audit, outbox records and idempotency receipt; scope every read/write by trusted tenant and legal entity; compare canonical payload fingerprints; and prove restart, crash, backup and restore behavior. Do not wire the legacy approval UI to a host adapter until these tests pass.

## Next

Inspect and obtain the host LocalDB implementation and supported transaction primitives. Then implement a database-backed adapter and run the same conformance scenarios against it before migrating manual journal posting.