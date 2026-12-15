# ky_accounting

**Status: transitional Flutter Accounting package; not yet a standalone, publishable capability.**

This package currently combines Flutter screens/widgets, Riverpod application state, legacy accounting workflows, exact-money posting contracts and repository implementations. Its dependencies are declared directly, but the package is not independently deployable until the host storage adapters are composed and the remaining consumer/test boundary is verified.

## Intended ownership

Accounting owns chart of accounts, journal lifecycle, ledger posting contracts, general ledger, trial balance, statements and period-close workflows. Commerce, Project, Workforce and Inventory integrate through explicit source adapters and must not create competing accounting ledgers.

## Package composition

- **Domain contracts:** exact Money and Accounting posting contracts; keep Flutter-independent where possible.
- **Persistence adapters:** optional host-owned implementations of Finance storage ports. SQLite remains a separate optional adapter.
- **Application/UI:** Flutter screens, Riverpod providers, navigation and export/share integrations.
- **Host integration:** trusted tenant/legal-entity context, authorization, key management, storage selection and migration composition.

The `ky_accounting.dart` barrel exposes domain contracts. The `ky_accounting_flutter.dart` barrel exposes Flutter host-composition providers separately.

## Storage injection

The Accounting package no longer imports the Kaysir local database service. The host must override:
- `financeSnapshotStorageProvider` for the seven non-ledger application snapshots;
- `postedLedgerSnapshotStoreProvider` with a reviewed Finance persistence adapter.

Both providers fail closed by default. The non-ledger snapshot store must be bound to trusted tenant and legal-entity context. The posted-ledger store must not use a global preference key or generic non-transactional key/value storage.

The existing logical snapshot keys and serialized payload shapes are retained. The host integration that still owns Kaysir must implement the legacy reader and verify/import historical data before changing physical storage. This package does not claim existing user data has been migrated.

## Important limitations

The posting coordinator and repositories do not by themselves prove durable atomic posting, idempotency, authorization, period locking, audit/outbox persistence or concurrency safety. Journal amount precision and exact-money adoption remain separate migration gates.

Do not treat internal file paths as a supported public API. Do not publish this transitional package until host composition, package resolution, tests and persistence migration evidence are complete.

See [Finance module family](../README.md), [Finance capability](../../../Docs/capabilities/finance/README.md), [M1-U host-injected storage](../../../Docs/capabilities/finance/M1U_HOST_INJECTED_SNAPSHOT_STORAGE.md) and [M0 consolidation baseline](../../../Docs/FINANCE_MODULE_CONSOLIDATION_M0.md).
