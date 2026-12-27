# M2-E — Awaited Report Release Mutations

## Scope

M2-E makes the Report Release center wait for both independent governance snapshots to hydrate and makes its sign-off/distribution actions await the repository persistence boundary before showing success.

It does not combine sign-off and distribution into one domain record or one snapshot key.

## Changes

- Both report-release notifiers retain their hydration future and record hydration failures instead of silently treating them as empty state.
- `ensureReady()` fails closed after a hydration failure and blocks new awaited mutations.
- Added awaited `recordResolutionAndPersist` and `clearResolutionAndPersist` operations for sign-off and distribution.
- A mutation only updates the notifier's published Riverpod state after the repository's awaited `persist()` completes.
- A failed write is retained as a pending persistence failure. Further mutations are blocked until `retryPendingPersistence()` succeeds, preventing duplicate audit events from a blind user retry.
- Report Release center now gates the screen on both stores' hydration. It presents loading and storage-error states rather than showing empty governance data as authoritative.
- Sign-off and distribution save/clear actions now await persistence; success feedback is emitted only after the write completes. A failed write offers an explicit retry action.
- Added tests for both stores: hydration failures block mutations; persistence failures do not publish state; retry persists the pending state and audit event once.

## Persistence semantics and remaining limits

For the local host-injected snapshot repository, an awaited `persist()` means the configured `FinanceSnapshotStore.write` future completed. This is the boundary available to this package; the host adapter must define what completion means for its backend.

This does not by itself prove multi-record transactional atomicity, cross-device synchronization, backup/restore, encryption, or crash durability beyond the guarantees of the injected store. Sign-off and distribution remain separate snapshots, so there is no cross-store transaction.

The existing synchronous notifier methods remain for compatibility and in-memory fixtures. Persisted UI actions must use the new awaited methods. New persisted consumers must not call the legacy synchronous methods and infer durability from notifier state.

## Validation

Regression coverage is in `test/accounting/states/financial_report_release_awaited_mutation_test.dart`. CI on Flutter 3.50.1 is the authoritative formatter/analyzer/test validation; no pass is claimed until GitHub Actions concludes.
