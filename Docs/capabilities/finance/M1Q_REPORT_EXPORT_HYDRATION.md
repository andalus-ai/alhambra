# Finance M1-Q — report export hydration boundary

## Purpose

M1-M through M1-P added hydration gates to the visible financial statement, report-release, notes and management-measure screens. The export path still had its own entry point: `FinancialReportExportDialog` reads the report pack and associated release/close providers, builds PDF or CSV bytes, and shares the artifact.

The statement screen disables its export button before hydration, but that is only a presentation-level guard. The dialog itself and its export callback must fail closed as well.

## Source findings

- `FinancialReportExportDialog.build` reads `financialReportPackProvider` and release context providers.
- `_export` captures report pack, posted adjustments, statutory filing summary, close evidence and package-integrity providers before calling `FinancialReportExportService.buildPdf/buildCsv`.
- The service builds document bytes; it does not own or receive trusted tenant authorization or ledger hydration state.
- The report-pack provider is synchronous and derives a pack from the financial statement controller. This milestone deliberately does not change that public provider contract or pretend that service-level generation independently proves data readiness.

## Changes

1. Wrap the export dialog UI in the existing `PostedLedgerHydrationGate`, so loading/failure states do not display report totals or export controls.
2. Re-read `postedLedgerHydrationStatusProvider` at the start of `_export`, before capturing report data or generating bytes. A stale callback or alternate dialog entry point therefore cannot bypass the gate.
3. Keep the PDF/CSV service as a deterministic transformation layer. Production entry-point readiness belongs at the application/UI boundary.
4. Update Finance `AGENTS.md` and the capability documentation index with export and tax/statutory labeling safeguards.

## Tax and statutory boundary

The source review found tax and VAT settlement services that classify ledger-derived entries using account-label heuristics and use legacy `double` arithmetic. The statutory filing service creates a readiness checklist, including annual corporate tax support. These are not validated jurisdictional tax computations, actual electronic filings or proof of statutory compliance. This PR does not change their algorithms, tax rates, legal references or output semantics; those need a separate jurisdiction-specific policy and accounting review.

## Explicit scope and limitations

- This closes the report-pack PDF/CSV dialog entry point only. It does not establish that every independent download/share/print path across Finance has been found.
- It does not change the synchronous report-pack provider contract, export service APIs, persisted data, report schemas, ledger records, keys or migrations.
- Hydration success is only a local read-availability signal. It does not establish durable commit, trusted tenant/legal-entity scope, exact Money, source completeness, authorization or tax/statutory correctness.
- Direct calls to the pure export service remain possible for tests and non-UI callers; any future production caller must enforce equivalent application-level readiness and scope checks.

## Validation

- Source reviewed against `main` at `701d71da1c75cb7260a52f03ad7701c87593364e`.
- Reuses existing `PostedLedgerHydrationGate` loading/failure/success widget coverage.
- No local Dart formatter, analyzer or Flutter test execution is claimed. GitHub Actions must be reviewed on the PR head before merge.
