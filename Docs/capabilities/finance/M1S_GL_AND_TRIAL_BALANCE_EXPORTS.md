# Finance M1-S — General Ledger and Trial Balance exports

**Base revision:** `fc39b413688f22eb8d8deffd63eaa6d0da5d75f9`  
**Branch:** `feat/finance-gl-trial-balance-exports-m1s`  
**Status:** implementation and focused unit tests added; CI validation pending.

## Scope

Replace the General Ledger and Trial Balance export placeholders with actual CSV and PDF artifact generation and native share flows.

## Implementation

### Shared export service

`ky_accounting/lib/accounting/services/ledger_report_export_service.dart` builds:
- General Ledger CSV and PDF from the supplied filtered posted-ledger transactions.
- Trial Balance CSV and PDF from the supplied `TrialBalanceReport`, including period, account rows, debit/credit totals, variance, balanced status and diagnostic count.
- UTF-8 CSV with BOM for spreadsheet compatibility.
- Formula-injection protection for untrusted text cells beginning with spreadsheet formula/control characters.
- PDF files using landscape A4 tables for readable multi-column reports.

### Screen integration

- General Ledger export now offers CSV and PDF and uses the active ledger filter.
- Trial Balance export now offers CSV and PDF and rebuilds the report using the current period and search filters.
- Both flows check posted-ledger hydration before reading source data and check it again immediately before sharing the generated artifact.
- PDF uses the existing `Printing.sharePdf` integration; CSV uses the existing `SharePlus` file-sharing integration.
- The previous unsupported Excel option was removed. No XLSX output is claimed.

### Tests

`test/accounting/services/ledger_report_export_service_test.dart` covers:
- CSV metadata, columns, transaction values, UTF-8 BOM and formula-injection escaping.
- Trial Balance rows and reconciliation summary fields.
- PDF signatures and artifact formats for both report types.

## Important accounting limitations

- These exports are derived from the posted-only projection used by the screens; they do not include the legacy demo/manual ledger provider.
- Current transaction and Trial Balance models still represent amounts as Dart `double` and do not carry an authoritative currency/scale contract. Exports explicitly label that limitation.
- A CSV/PDF export is a presentation artifact, not a signed, immutable, statutory or audited report package.
- This work does not establish tenant/legal-entity authorization, durable storage, exact Money, tax compliance, or production posting readiness.
- Exporting an empty report is allowed and produces an empty report with its metadata; it does not fabricate rows.

## Validation

- Focused unit tests added; local Flutter/Dart execution is not claimed.
- GitHub Actions results must be checked on the PR head before merge.
- No persisted schema, snapshot key, financial record, serializer or migration changed.
