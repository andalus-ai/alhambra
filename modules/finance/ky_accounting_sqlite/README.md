# ky_accounting_sqlite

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
- The adapter persists the current LedgerPosting JSON representation. That model still uses double amounts; exact Money integration is required before production financial posting.
- Canonical fingerprint calculation and replay/conflict policy belong to the application service and must execute inside the unit of work.
- Outbox leasing, retry, dead-letter handling and publishing belong to a separate dispatcher.
- Tenant/company IDs are persisted and part of idempotency scope; the caller must derive them from trusted authenticated context, not request payloads.

Run tests with `dart test` from this package directory.
