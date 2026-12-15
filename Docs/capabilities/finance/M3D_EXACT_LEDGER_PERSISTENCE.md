# M3-D — Exact-money immutable ledger persistence

## Implemented boundary

- `ExactLedgerPosting` and `ExactLedgerPostingLine` are immutable, versioned records using the shared `ky_money` Money type.
- A posted record requires at least two lines, one currency and exact debit/credit equality.
- JSON decoding rejects unsupported versions, unknown sources/sides and malformed Money values.
- Canonical JSON sorts object keys recursively while preserving journal line order.
- SHA-256 fingerprint excludes generated posting ID and posting timestamp, while including business fields and exact Money values.
- `ExactAccountingPostingTransaction` is an additive persistence extension; legacy `LedgerPosting` contracts are unchanged.

## Persistence boundary and current limitation

The SQLite adapter still persists legacy postings in its existing schema. This milestone introduces the exact-ledger model, canonical fingerprint and a separate transaction port, but does **not** yet claim that exact postings are durably stored by SQLite. A follow-up adapter migration must introduce a versioned schema, atomic exact-posting/idempotency writes, and compatibility tests before the application service can use it.

The legacy and exact APIs must not be mixed in one posting workflow. No legacy `double` payload is converted automatically.

## Required next steps

1. Implement SQLite schema migration and exact transaction implementation.
2. Enforce exact source identity uniqueness and same-fingerprint replay / changed-fingerprint conflict in the posting coordinator.
3. Add exact posting audit/outbox writes in the same transaction.
4. Test rollback, restart, concurrent replay, tenant isolation and old-schema upgrade.
5. Add a migration report for any persisted legacy posting data before enabling new production flows.
