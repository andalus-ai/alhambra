# ky_accounting_sqlite

Compatibility package for the legacy double-based SQLite posting adapter. The neutral exact-money posting and Accounting master-data implementations now live in `alhambra_accounting_sqlite`; this package forwards those public APIs for existing imports while retaining the legacy `ky_accounting` adapter. New neutral consumers should depend directly on `alhambra_accounting_sqlite`.

Optional SQLite persistence adapter for the accounting posting transaction contract.

## Usage

Add this package only to deployments that choose embedded, single-host SQLite persistence. The core ky_accounting package remains database-vendor independent.

```dart
final unitOfWork = SqliteAccountingPostingUnitOfWork.open('/var/lib/app/accounting.sqlite');
try {
  await unitOfWork.runInTransaction((tx) async {
    // Validate the trusted posting request, perform source replay lookup,
    // then write posting + idempotency + audit + outbox through tx.
  });
} finally {
  await unitOfWork.close();
}
```

The adapter enables SQLite foreign keys, WAL and a bounded busy timeout. It uses BEGIN IMMEDIATE so concurrent writers serialize before replay lookup. A composite database key enforces source identity uniqueness across tenant, company, source system, source type, source ID and event version.

## Boundaries

- SQLite is for embedded/local single-host deployment; use a server database adapter for multi-host services.
- The legacy adapter continues to persist the current LedgerPosting JSON representation. For exact-money postings, use SqliteExactAccountingPostingUnitOfWork and its separate exact table family; it stores versioned ExactLedgerPosting JSON without rewriting legacy records.
- Canonical fingerprint calculation and replay/conflict policy belong to the application service and must execute inside the unit of work.
- Outbox leasing, retry, dead-letter handling and publishing belong to a separate dispatcher.
- Tenant/company IDs are persisted and part of idempotency scope; the caller must derive them from trusted authenticated context, not request payloads.

Exact posting and companion records must be written through one `runExactInTransaction` callback. A unit-of-work instance permits only one active transaction at a time: nested/overlapping calls fail before touching SQLite, and transaction handles become unusable after commit or rollback. Do not retain a transaction object or use it outside its callback. Read exact outbox rows with explicit tenant and company scope. The exact adapter deliberately rejects legacy transaction methods; do not mix exact and double-based records in one workflow. See [M3-E exact SQLite ledger persistence](../../../Docs/capabilities/finance/M3E_SQLITE_EXACT_LEDGER.md) for schema, replay and migration boundaries.

Run tests with `dart test` from this package directory.

## Master-data schema migration

The exact SQLite schema marker is now version 2. The v1-to-v2 migration is
additive: it retains exact-ledger tables and legacy posting tables/payloads,
and adds scoped tables for:

- Chart-of-accounts records, revisions, parent references and canonical code
  uniqueness within tenant + legal entity + company.
- Financial periods and optimistic revisions.
- Immutable financial-period audit evidence with scoped idempotency.
- Transactional master-data outbox messages.

Financial-period date columns use canonical `YYYY-MM-DD` calendar-date strings.
SQLite triggers reject inclusive date-range overlaps on insert and range update.
The adapter's `BEGIN IMMEDIATE` writer transaction serializes competing writes,
so the overlap check and mutation must execute in the same transaction.

**Boundary:** `SqliteAccountingMasterDataUnitOfWork` now implements the neutral
`AccountingMasterDataUnitOfWork` contract on the same SQLite connection and
`BEGIN IMMEDIATE` transaction engine as exact posting. Construct it with a
trusted `AccountingPersistenceScope` supplied by the host; never derive scope
from request or account payloads. Account-code lookup canonicalizes with
`trim().toUpperCase()` and uniqueness is enforced within tenant + legal entity
+ company. Account and period replacements require the expected revision.
Period ranges are inclusive and overlap is rejected by database triggers.
Period audit rows are immutable, and audit/outbox writes participate in the
same transaction as the period mutation when called within one callback.

The adapter exposes no delete operation for accounts, periods or audit. It
also does not infer host authorization, account policy, period-close approval,
outbox delivery, or deployment suitability. Those remain application/host
responsibilities. Run the package tests with `dart test` from this package.
