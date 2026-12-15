# Finance M1-M — financial statement and period-close hydration boundary

## Purpose

M1-L gated the General Ledger, Trial Balance and Journal Approval entry points. This milestone closes the next critical gap: Financial Statements, report release and Period Close were still able to derive or act on ledger-backed results without explicitly requiring successful posted-ledger hydration.

## Source findings

- `financialEntriesProvider` previously projected `combinedLedgerProvider`, which concatenates persisted postings with `ledgerProvider`'s legacy `trx_dummy` demo transactions.
- `FinancialStatementsScreen` exposed statement values and an export action without observing posted-ledger hydration status.
- `financialReportPackProvider` derives report packs from `financialStatementsControllerProvider`; the Report Release screen consumes that pack and its integrity/release controls.
- `PeriodCloseWorkflowScreen` derives its checklist and close workflow from the financial statement controller, and its closing-entry action read `postedLedgerProvider` directly without an explicit hydration guard.
- The M1-L hydration gate source on main also contained a redundant closing parenthesis in GL and Trial Balance screen build methods; this milestone removes those syntax defects.

## Changes

1. Financial statement entries now map only `postedLedgerProvider` postings through the existing `PostedLedgerTransactionAdapter`. The demo/manual transaction stream is excluded from the statement projection.
2. Financial Statements hides the statement body while hydration is loading or failed and disables its export action until hydration succeeds.
3. Report Release hides report-pack-derived release controls until hydration succeeds.
4. Period Close hides ledger-derived close readiness while hydration is unavailable, disables closing-entry and close-period actions, and repeats the hydration check inside both action handlers.
5. Removes redundant closing parentheses from the M1-L GL and Trial Balance screens.
6. Updates the Finance family agent guidance and capability index.

## Correctness boundaries

- The projection still adapts legacy `LedgerPosting` values to a `double`-based `LedgerTransaction`/financial-entry model. This removes demo contamination but does not complete exact-Money migration or prove monetary precision.
- The local posted-ledger snapshot is still not proven durable, transactionally authoritative, tenant-scoped or encrypted. Hydration success is a narrow read/decoding condition only.
- The existing GL view still contains a legacy demo/manual projection; this milestone does not label it authoritative or remove it.
- Report notes, management-measure, statutory filing, tax, and all other secondary report/export entry points still require a complete consumer inventory. This PR covers the central statement, report-release and period-close routes.
- A closing-entry action remains non-production-ready until it uses the durable PostingCoordinator and a real adapter returning a commit receipt after atomic ledger/idempotency/audit/outbox commit.

## Validation

- Source-level inspection of the affected providers and screens completed against current `main`.
- Reusable hydration gate widget tests from M1-L remain the shared UI behavior test.
- Added a provider regression test proving that a populated legacy demo ledger does not contaminate financial statement entries.
- No Dart formatter, analyzer or Flutter test execution is claimed in this environment. CI must be reviewed before merge.
- No persisted records, schema versions, storage keys or historical ledger payloads are modified.
