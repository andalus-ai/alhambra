# M3-E — SQLite exact-money ledger persistence

## Scope

This milestone adds an exact-ledger SQLite adapter alongside the legacy adapter. It does not rewrite or reinterpret historical `LedgerPosting` JSON.

## Storage and transaction contract

- Exact postings use a separate table family and a dedicated schema marker, leaving the legacy schema and `PRAGMA user_version` unchanged.
- The exact posting payload is versioned JSON from `ExactLedgerPosting`; exact Money values retain coefficient, scale and currency.
- Tenant and company are stored on the posting row and repeated in composite foreign keys for idempotency, audit and outbox.
- Source idempotency is unique over tenant, company, source system, source type, source ID and event version.
- `BEGIN IMMEDIATE` serializes SQLite writers before replay lookup and write.
- Posting, idempotency evidence, audit and outbox must be written through one `runExactInTransaction` callback.
- Exact outbox reads require tenant and company scope and return committed rows only.

## Replay protocol

Within one exact transaction:
1. Read idempotency record by the full source identity.
2. If present and fingerprint matches, return the existing posting as a replay.
3. If present and fingerprint differs, reject the request as a conflicting replay.
4. Otherwise insert the exact posting, idempotency record, audit record and outbox event.
5. A unique-key race or any later failure aborts the whole transaction; the caller may retry and re-read the source identity.

The adapter exposes both posting and idempotency lookups; the application coordinator owns the same-fingerprint return / changed-fingerprint conflict decision. Database uniqueness is the final concurrency guard.

## Compatibility and deployment

- Legacy tables and legacy double-based JSON are not migrated or rewritten.
- No automatic conversion from legacy amounts is permitted without verified currency, scale, rounding and provenance.
- This adapter is for embedded/single-host SQLite. Multi-host services require a server database adapter with equivalent transactional and uniqueness guarantees.
- Authorization, trusted tenant context, account eligibility and authoritative accounting-period validation remain application/domain responsibilities and must execute before durable commit.
- Outbox leasing, retries, dead-letter handling and publishing remain dispatcher responsibilities.
- The exact adapter deliberately rejects legacy transaction methods to prevent mixed exact/legacy posting workflows.

## Validation required

Package tests must cover exact commit, rollback after each write boundary, same-fingerprint replay, changed-fingerprint conflict, duplicate concurrent source identity, tenant/company isolation, durable close/reopen, schema upgrade with pre-existing legacy rows, and committed outbox visibility. Do not enable production posting until these tests and authorization/period integration pass.
