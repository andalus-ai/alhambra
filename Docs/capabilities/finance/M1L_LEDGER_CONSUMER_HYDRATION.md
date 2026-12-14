# Finance M1-L — ledger consumer hydration boundary

## Purpose

M1-K made posted-ledger hydration failures observable. M1-L applies that status to the first high-risk UI consumers so a pre-hydration empty list or a corrupt snapshot cannot be presented as a valid empty general ledger or trial balance.

## Consumer changes

- Added `PostedLedgerHydrationGate`, a reusable UI boundary with explicit loading, failed/corrupt and successfully hydrated states.
- General Ledger (`GLScreen`) renders its totals, filters and rows only after successful hydration. Its manual-entry action is disabled until then.
- Trial Balance renders its summary, diagnostics, close checklist and rows only after successful hydration.
- Journal Approval keeps the review queue available, but disables posting and displays a warning until ledger hydration succeeds.
- A retry invalidates the posted-ledger provider. The notifier resets the status to loading before attempting the next hydration, avoiding a stale error state during retry.

## Correctness boundaries

- A successful hydration means only that the current legacy snapshot was read and decoded according to M1-K. It does not prove durable transactional posting, tenant isolation, encryption, backup/restore, or authoritative general-ledger status.
- The existing manual/demo `LedgerTransaction` stream remains mixed into the legacy GL projection. This milestone gates its display but does not make demo transactions authoritative or remove them.
- Journal posting still uses the legacy in-memory/snapshot flow. Hydration gating prevents posting against an unverified ledger; it does not replace the posting coordinator or create a durable commit.
- The status provider is the single source for consumer gating. New balance, ledger, trial-balance, close and financial-statement consumers must use the same boundary rather than infer readiness from an empty/non-empty list.

## Tests and validation

Added widget coverage for loading, error and successful hydration states. The nested `ky_accounting/pubspec.yaml` still omits direct runtime dependencies and the external `kaysir` host package is unavailable in this checkout. No Dart formatter, analyzer, Flutter test or CI pass is claimed here. Run the widget tests and analyzer in the host-integrated workspace before merging.

## Remaining consumer inventory

This is the initial critical-consumer migration, not proof that every financial report has been migrated. Continue tracing any screen/provider that reads `postedLedgerProvider`, `combinedLedgerProvider`, or derives balances/statements from legacy GL state. In particular, review financial statement/report entry points and exports before treating their output as authoritative.

## Dependency

Rebased onto current `main` after the M1-J/M1-K dependencies merged. No older stacked branch ancestry is required.
Stacked on M1-J (`fix/finance-posted-ledger-append-only-m1j`), which now contains merged M1-K. Merge M1-J first, then retarget this PR to `main`.
