# Finance M1-P — secondary report hydration boundary

## Purpose

M1-M gated the central Financial Statements, Report Release and Period Close flows. A follow-up source review found two additional report-pack-derived screens that still rendered report summaries and review actions without the shared posted-ledger hydration boundary.

## Source findings

- `FinancialReportNotesCenterScreen` reads `financialReportPackProvider` and derives disclosure-review context from the selected reporting period. It previously rendered the report framework and disclosure checklist immediately.
- `FinancialReportManagementMeasureScreen` reads `financialReportPackProvider`, management-measure reconciliations and release-readiness providers. It previously rendered reconciliation summaries, release checks and audit-evidence actions without observing posted-ledger hydration.
- The existing `PostedLedgerHydrationGate` already provides loading, failure/retry and success states, with widget tests covering all three.

## Changes

1. Wrap the Financial Notes body in `PostedLedgerHydrationGate`.
2. Wrap the Management Measures body in the same gate.
3. Keep navigation in each AppBar available. Management-measure register maintenance actions remain in the AppBar; they edit supplemental metadata and do not post or alter ledger records. Their outputs are not presented as reconciled report results while the body is gated.
4. Extend Finance family agent guidance and link this milestone from the Finance capability index.

## Explicit scope and limitations

- This closes the two identified secondary report screens only. It does not claim a complete inventory of statutory filing, tax calculations/returns, dashboard summaries, alternate exports, deep links or downstream consumers.
- The gate is a UI/read boundary. It does not establish durable storage, trusted tenant/legal-entity scope, exact-money arithmetic, accounting policy correctness or statutory compliance.
- Management-measure repositories still have their separately documented hydration/persistence limitations. This change does not make their writes durable or transactionally authoritative.
- No ledger records, storage keys, schemas, serializers, migrations or posting behavior are changed.

## Validation

- Source review was performed against `main` at `6057930d8e9d6d26b891d0aa97ff5d6cb426a55b`.
- Reuses the existing `posted_ledger_hydration_gate_test.dart` loading/error/success widget coverage.
- No local Dart formatter, analyzer or Flutter test execution is claimed. GitHub Actions must be reviewed on the PR head before merge.
