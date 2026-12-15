# Finance M1-R — Authoritative consumer and export boundary inventory

**Audited revision:** `6a34a93cfbbfa4249dd64c70eb6bd39c3121d452` (main before this milestone)  
**Implementation branch:** `feat/finance-authoritative-ledger-consumers-m1r`  
**Status:** targeted GL and Trial Balance read-source repair implemented; broader consumer inventory remains bounded, not exhaustive.

## Objective

Trace the source of figures presented by the principal Accounting consumers and distinguish authoritative posted-ledger data from demo/manual operational data. A hydration gate is necessary but insufficient: a screen must both wait for hydration and derive authoritative figures exclusively from posted records.

This milestone does not claim a complete repository-wide runtime call graph. It records directly inspected source paths and preserves unknowns where dynamic routes, external packages, generated code or downstream consumers were not proven.

## Findings and repairs

### 1. General Ledger and Trial Balance previously mixed sources

Before this change:

- `combinedLedgerProvider` concatenated `ledgerProvider` (initialized from `trx_dummy`, mutable in-memory transactions) with `postedLedgerProvider` projections.
- `GLScreen` and `TrialBalanceScreen` were already hidden behind `PostedLedgerHydrationGate`, but both calculated from `combinedLedgerProvider`.
- The GL Add Transaction dialog inserted directly into `ledgerProvider`; it did not create or approve a journal and did not post to the persisted ledger.
- The GL export chooser and Trial Balance export action currently show queue/snackbar feedback; source inspection did not establish actual export bytes or durable delivery from those paths.

**Repair in this branch:**

- Added `postedLedgerTransactionsProvider`, a reusable projection of `postedLedgerProvider` through `PostedLedgerTransactionAdapter`, ordered by date and ID.
- Changed GL filtering and Trial Balance report construction to use that posted-only projection.
- Changed the GL Add action to navigate to Journal Approval; removed the in-memory transaction editor from the authoritative GL screen.
- Retained `combinedLedgerProvider` as a documented legacy/demo compatibility composition. It must not be used for authoritative GL, Trial Balance or financial statements.
- Extended the existing provider test to assert the posted-only projection excludes the seeded manual/demo stream.

### 2. Financial statements and report pack

Inspected paths:

- `accounting/states/fin_statement/financial_provider.dart`
- `accounting/states/fin_statement/financial_report_pack_provider.dart`
- `accounting/screens/fin_statement_screen.dart`

`financialEntriesProvider` derives statement entries from `postedLedgerProvider` through `PostedLedgerTransactionAdapter`; it does not consume `combinedLedgerProvider`. `financialReportPackProvider` builds from `financialStatementsControllerProvider`, which in turn uses `financialEntriesProvider`.

The Financial Statements screen is wrapped in `PostedLedgerHydrationGate`; its export action is disabled until hydration succeeds. The provider itself remains synchronous and can technically be read by other consumers without a UI gate. The full set of dynamic/external consumers is not proven by this bounded inspection.

**Important limitation:** the current projection and report models still use legacy `double` values. This is not exact-Money or statutory-report correctness evidence.

### 3. Report review, release and close consumers

Directly inspected screens and their current boundary:

| Consumer | Inspected behavior |
|---|---|
| `financial_report_release_center_screen.dart` | Uses report-pack and release providers; body is hydration-gated. |
| `financial_report_notes_center_screen.dart` | Uses report pack and disclosure-review providers; body is hydration-gated. |
| `financial_report_management_measure_screen.dart` | Uses report pack, reconciliation and release-readiness providers; body is hydration-gated. |
| `period_close_workflow_screen.dart` | Body is hydration-gated; close/post handlers re-check hydration before acting. |
| `journal_approval_screen.dart` | Posting controls check hydration; posting action also uses the period-posting guard. |
| `trial_balance_screen.dart` | Now derives its report from the posted-only projection and remains hydration-gated. |
| `gl_screen.dart` | Now derives its rows and filters from the posted-only projection and remains hydration-gated. |

These are read-availability boundaries, not proof of durable storage, trusted tenant/legal-entity scope, authorization, atomic posting or exact monetary arithmetic.

### 4. Report export and sharing

The directly inspected report-pack export path is:

`FinancialStatementsScreen → FinancialReportExportDialog → FinancialReportExportService`

- The dialog is wrapped in `PostedLedgerHydrationGate`.
- Its `_export` callback re-checks `postedLedgerHydrationStatusProvider` before capturing report providers or generating bytes.
- PDF output uses `Printing.sharePdf`; CSV output uses `SharePlus`.
- The export service is a byte transformation service, not a persistence, authorization or source-completeness boundary.

Other inspected export affordances:

- GL offers XLSX/CSV/PDF choices but the inspected handlers only show snackbar feedback; actual file generation/share was not demonstrated.
- Trial Balance export currently shows a queued snackbar; actual file generation/share was not demonstrated.

The broader legacy Finance family still contains backup/restore and operational inventory export paths. Those are not report-pack exports and need separate ownership and compatibility review. Inventory export belongs to Inventory, not Accounting.

### 5. Dashboard and cross-capability consumers

The repository tree contains generic Dashboard UI/plugin sources and non-Finance financial summary models in Commerce and Project. This milestone did not establish direct runtime reads of `financialEntriesProvider`, `financialReportPackProvider` or `combinedLedgerProvider` from every dashboard, commerce, project, host or external package.

Do not infer absence from the bounded inspection. Follow-up work must inspect:
- direct provider imports/references across the full repository;
- route registration and deep-link entry points;
- exports, print/share/download and backup/restore entry points;
- host dashboards and cross-capability read models;
- generated code, external packages and downstream applications.

Operational KPIs (orders, collections, cash sessions, inventory movement, project progress) must retain their owning capability and source semantics. They must not be presented as posted Accounting balances merely because their values are monetary.

## Source-of-truth rules

1. Authoritative General Ledger, Trial Balance, and financial-statement figures must derive only from posted journal records.
2. Hydration must complete successfully before presenting authoritative balances or allowing financial export/post/close actions.
3. Keep demo/manual transaction providers separate and explicitly labelled; never merge them into authoritative projections.
4. Creating a journal is a workflow through Journal Approval and the posting boundary, not a mutation of a UI-only ledger list.
5. Export/share/print handlers must re-check readiness at the action boundary; disabling a button is not sufficient.
6. A local hydrated snapshot does not prove tenant isolation, authorization, durable commit, exact Money, source completeness or statutory correctness.
7. Do not remove `combinedLedgerProvider` or legacy routes until every consumer and persisted compatibility dependency has been traced.

## Changed files

- `modules/finance/ky_accounting/lib/accounting/states/gl/ledger_provider.dart`
- `modules/finance/ky_accounting/lib/accounting/states/gl/filter_provider.dart`
- `modules/finance/ky_accounting/lib/accounting/screens/gl_screen.dart`
- `modules/finance/ky_accounting/lib/accounting/screens/trial_balance_screen.dart`
- `modules/finance/ky_accounting/test/accounting/states/fin_statement/financial_provider_test.dart`
- `modules/finance/AGENTS.md`
- `Docs/capabilities/finance/README.md`

## Validation and limitations

- Source review was performed against the audited main revision and the resulting branch files.
- The existing financial-provider test was extended to assert that the new projection contains posted journal lines and excludes the seeded legacy manual stream.
- No local Dart formatter, analyzer or Flutter test run is claimed.
- GitHub Actions must be reviewed on the PR head before treating CI as passed.
- No persisted schema, snapshot key, serializer, stored financial record, migration or external adapter was changed.
