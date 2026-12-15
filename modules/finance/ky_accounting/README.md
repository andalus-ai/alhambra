# ky_accounting

**Status: accounting consolidation candidate; not yet a stable standalone plugin.**

This package contains legacy accounting screens alongside newer accounting_core models, validation and posting-service code. Its public library barrel is currently empty, and the package manifest does not yet express the complete dependency surface.

## Intended ownership

Accounting is the Finance sub-capability responsible for chart of accounts, journal lifecycle, ledger posting, general ledger, trial balance, statements and period close. Source documents from Commerce, Project, Workforce and Inventory should enter through explicit adapters.

## Host storage composition\n\nThe Accounting package no longer imports the legacy Kaysir local database service. The host must override `financeSnapshotStorageProvider` for non-ledger snapshots and `postedLedgerSnapshotStoreProvider` with an approved Finance persistence adapter. Both are fail-closed by default. The host adapter must preserve the existing snapshot keys and JSON payloads during a verified migration.\n\n## Important limitations

The inspected posting service constructs an in-memory posting; it does not by itself prove durable atomic posting, idempotency, company/tenant authorization, period locking, audit/outbox persistence or concurrency safety. Journal amount precision also requires correction before authoritative use.

Do not treat internal file paths as a supported public API. Recover the public barrel, exact arithmetic and host-injected persistence/authorization ports before independent release.

See [Finance module family](../README.md), [Finance capability](../../../Docs/capabilities/finance/README.md) and [M0 consolidation baseline](../../../Docs/FINANCE_MODULE_CONSOLIDATION_M0.md).
