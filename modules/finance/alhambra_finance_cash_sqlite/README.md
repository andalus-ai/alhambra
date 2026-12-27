# Alhambra Finance Cash SQLite

Optional persistence adapter for `alhambra_finance_cash`. It implements the
Cash transaction ports over the host-injected `alhambra_data.Database`
contract. It is not a domain dependency and does not open, close, encrypt,
back up or recover the host database.

## Responsibilities

- Cash-owned schema marker and transactional migrations.
- Scoped account persistence and lifecycle transitions.
- Immutable movement and count records with exact Money serialization.
- Per-account signed ledger entries used to derive balances.
- Optimistic account revisions and atomic same-currency transfers.
- Durable idempotency records using the canonical serialized command payload.
- Append-only audit and outbox records in the same transaction.

## Composition

The host opens and configures a database, applies `CashSqliteMigrator`, then
injects `CashSqliteUnitOfWork(database)` into the application layer. The
package depends only on `alhambra_data` and the Cash domain. The pure-Dart
`alhambra_data_sqlite` implementation is a test dependency, not a runtime
dependency, so another platform/database adapter can implement the same
contract.

## Guarantees and limits

- Every table uses tenant + legal-entity composite identity.
- Account code uniqueness is scoped to tenant/legal entity.
- Amounts are stored as integer coefficient strings + scale + currency; no
  SQLite REAL or Dart double is used for authoritative amounts.
- Transfers write both signed entries and increment both revisions atomically.
- A retry with the same idempotency key and identical canonical payload
  returns the original movement receipt; changed payload reuse conflicts.
- Movement, entry, idempotency, audit and outbox writes share one transaction.
- Count, audit and outbox writes share one transaction.
- Movement, entry, count, idempotency, audit and outbox tables are append-only
  at the SQL layer.
- All account kinds reject negative balances by default. Bank overdraft or
  clearing-account negative-balance semantics require a future explicit,
  injected policy; they are not implicitly enabled.
- Opening balance is a one-time first movement. FX is not supported by a
  single cash transfer.
- Account status and revision changes are transactional; closed accounts are
  terminal and must have zero balance.

The adapter relies on the supplied `Database.transaction` implementation for
atomicity. The shared SQLite adapter uses `BEGIN IMMEDIATE` and serializes
operations on one connection. That does not itself prove cross-process
coordination for arbitrary database implementations. Production hosts must
test their selected database/connection topology, crash recovery, filesystem
durability and backup/restore behavior.

## Not included

No authorization engine, approval workflow for cash variance, outbox delivery
worker, server adapter, native mobile SQLite adapter, POS shift-close mapper,
Accounting journal mapper or legacy data migration is included. The host must
authorize commands before opening a transaction and must not dispatch outbox
events before commit. A committed outbox row is pending delivery, not proof
that a downstream consumer processed it.

## Verification

Run from this package:

```sh
dart pub get
dart format --output=none --set-exit-if-changed lib test
dart analyze
dart test
```

Tests use an in-memory `Sqlite3Database`; they exercise transaction rollback,
idempotency replay/conflict, revision conflicts, exact balances, tenant scope,
transfers, cash-count persistence, overdraft rejection and immutable evidence.
