# Finance module family

**Status:** Transitional capability family; not yet a verified standalone plugin or production accounting package.

## Purpose

The Finance family contains legacy accounting, general-ledger, billing, cash, wallet, closing, currency and financial-core implementations. Its target is an independently selectable financial capability family. Accounting is the system of record for journals, ledger balances, accounting periods and financial statements.

## Ownership

- Accounting owns chart of accounts, journal lifecycle, general ledger, trial balance, accounting periods, closing and financial statements.
- Receivables and payables own their operational subledgers and expose accounting events/journal drafts through explicit contracts.
- Billing owns invoice lifecycle; it does not directly mutate the general ledger.
- Treasury/cash management owns bank and cash operational workflows and reconciliation; approved results enter Accounting through controlled posting.
- Tax owns jurisdiction-specific tax calculation/configuration; Accounting records tax liabilities/assets and disclosures.
- Fixed assets owns asset lifecycle and depreciation schedules; Accounting records approved acquisition, depreciation and disposal journals.
- Inventory/Supply Chain owns stock, warehouses, quantities and movements. Finance consumes approved valuation events; `modules/finance/inventory` is legacy ownership leakage pending consumer-safe migration.
- Syirkah is a specialized finance policy pack, not a second general ledger.
- POS, Commerce and Project remain independently selectable. They integrate through host-injected source adapters and must not own duplicate ledgers or money types.

## Current structure

The family is transitional and heterogeneous. See [Finance consolidation baseline](../../Docs/FINANCE_MODULE_CONSOLIDATION_M0.md) for the audited inventory, risks and migration plan. Do not infer package/plugin readiness from folder names.

## Accounting architecture

See [Accounting core domain contract](../../Docs/ACCOUNTING_CORE_DOMAIN_CONTRACT_M2B.md) for canonical concepts, posting invariants, package boundaries, workflows and implementation gates.

## Required safeguards

- Use the shared exact Money/Currency contract; never use `double` for authoritative amounts.
- Require trusted tenant/company scope, permissions and an open accounting period.
- Balance every journal by currency and ledger policy before posting.
- Persist journal header, lines, idempotency identity, audit and outbox atomically.
- Posted entries are immutable; correct them with reversal/adjustment entries.
- Use stable source identities and at-least-once outbox delivery with consumer deduplication.
- Keep domain contracts Flutter-independent and persistence/UI/provider implementations behind injected ports.

## Verification

Before changing a family, inspect its package manifest, public exports, tests, imports, route/provider registrations and persisted-data consumers. Run the repository dependency graph scanner and manually review dynamic registrations, generated code and serialized keys. No source migration or deletion is authorized by this README.
