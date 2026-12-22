# M2-D — Report Release Snapshot Durability Boundary

## Scope

This milestone hardens the existing host-injected snapshot adapters used by the independent report-release sign-off and distribution repositories. It does not introduce another storage abstraction, a new persistence provider, or a second release-readiness calculation.

The canonical keys remain:

- `accounting.financial_report_release_signoffs.snapshot.v1`
- `accounting.financial_report_release_distribution.snapshot.v1`

The host continues to provide `FinanceSnapshotStorage` and bind each `FinanceSnapshotStore` to trusted tenant and legal-entity scope. The Accounting package does not supply an unscoped global preference implementation.

## Changes

- Snapshot readers now require the explicitly supported `schemaVersion: 1`.
- The `resolutionsByPeriod` field must be an object whose period values are arrays of JSON objects.
- The `auditEvents` field must be an array of JSON objects.
- Unsupported versions and malformed collections/entries throw `FormatException`; they are not silently converted into an empty snapshot or partially skipped.
- Added shared regression coverage for both independent snapshot formats.

## Important boundary: not yet a durable workflow guarantee

The current repository mutation methods are synchronous and schedule snapshot writes asynchronously. The Riverpod notifiers also hydrate asynchronously and currently suppress hydration exceptions rather than exposing a load/error state to the report-release UI.

Consequently, these changes prove strict snapshot decoding only. They do **not** prove that a user-visible sign-off/distribution action has durably committed before the UI reports success. They also do not establish atomic coupling between resolution and audit-event writes, crash-safe ordering, encryption, backup/restore, cross-device consistency, tenant authorization, or transaction guarantees.

Do not describe a release-control state as durably saved based only on a synchronous notifier mutation. Do not treat a hydration failure as a valid empty release-control state. The next application-boundary milestone must introduce an awaited mutation/result contract and an observable loading/error state, while preserving the separate sign-off and distribution repositories and their independent semantics.

## Validation

The new tests cover supported empty snapshots, unsupported schema versions, malformed resolution collections, malformed audit collections and malformed entries for both repository snapshots. Flutter 3.50.1 formatter, analyzer and test results are determined by GitHub Actions; no pass is claimed until those checks conclude.
