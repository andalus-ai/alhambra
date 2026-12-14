# M3-B SQLite Accounting Posting Adapter

**Status:** SQLite persistence adapter implemented with focused tests. Production posting remains gated on exact Money, canonical fingerprints, and authorization/period validation integration.

## Implementation

The new ky_accounting_sqlite package implements the M3-A persistence port using the repository's existing sqlite3 technology. Keeping it in a separate package preserves the database-vendor-independent ky_accounting core and lets product compositions opt into SQLite only when appropriate. See the package README for setup.

- Uses BEGIN IMMEDIATE before replay lookup to serialize competing writers.
- Persists posting JSON, the composite tenant/company/source/event-version idempotency key, audit and outbox records in one transaction.
- Enforces primary, foreign and unique keys in SQLite.
- Rolls back all records on any callback/write failure.
- Enables foreign keys, busy timeout and WAL for file-backed databases.
- Exposes committed outbox rows; leasing, retry and dead-letter handling remain the dispatcher's responsibility.
- Supports injected database composition and a durable path-opening factory.

## Schema

Version 1 creates accounting_postings, accounting_posting_idempotency, accounting_posting_audit and accounting_posting_outbox. Foreign keys prevent idempotency, audit and outbox records from referring to nonexistent posting headers.

## Validation coverage

1. Atomic commit across all four record groups.
2. Full rollback after an outbox uniqueness failure occurring after earlier writes.
3. Database-enforced duplicate source identity rejection.
4. Recovery of posting and outbox after closing and reopening a file-backed database.

## Production gates and limitations

- LedgerPosting still serializes monetary amounts as double. SQLite faithfully persists this legacy representation; it does not make it financially exact.
- The adapter does not calculate canonical fingerprints or decide same-fingerprint replay versus conflicting payload; the application service must compare them inside the unit of work.
- It does not implement outbox leases/retries/DLQ, authorization, account/period validation, trusted tenant context or multi-host coordination.
- SQLite is appropriate for single-host embedded/local deployment. Multi-instance/server deployment requires a server database adapter with equivalent transaction and uniqueness semantics.
- Do not enable production posting until exact Money/currency integration, canonical fingerprint generation, authorization and authoritative period checks are integrated and concurrency/rollback conformance tests pass.
