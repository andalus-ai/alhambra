# Finance Dependency and Consumer Audit (M1)

**Status:** Source inspection completed for the finance tree and selected host/consumer surfaces; repository-wide reference tracing remains incomplete and is explicitly gated below.  
**Audited ref:** `main` at `a88e0038f66a35695c4e66f33cecfb53612b97d1`  
**Scope:** `modules/finance/**`, package manifests/public barrels/tests, Alhambra host manifest, Project finance surfaces, Commerce/POS payment models, and legacy design-system registration.

## 1. Audit coverage

The current recursive Git tree contains 6,828 tracked files; 1,112 paths are under `modules/finance/**`. The Finance subtree still has 12 top-level families and six nested package manifests. The six nested package families are `acc_core`, `acc_gl`, `ky_accounting`, `ky_billing`, `ky_currency` and `ky_financial_core`.

| Family | Dart files | Test files | Package manifest | Current classification |
|---|---:|---:|---|---|
| `acc_core` | 2 | 1 | Yes | Placeholder package |
| `acc_gl` | 2 | 1 | Yes | Placeholder package |
| `accounting` | 15 | 0 | No | Legacy accounting screens/models/providers |
| `billing` | 2 | 0 | No | Legacy billing surface |
| `cash` | 9 | 0 | No | Legacy cashbook surface |
| `ewallet` | 1 | 0 | No | Incomplete wallet surface |
| `financial_closing` | 2 | 0 | No | Closing/Syirkah standalone app |
| `inventory` | 27 | 0 | No | Inventory domain leakage |
| `ky_accounting` | 548 | 1 | Yes | Mixed legacy UI and newer accounting draft core |
| `ky_billing` | 416 | 1 | Yes | Mixed legacy billing UI and placeholder package API |
| `ky_currency` | 3 | 1 | Yes | Currency conversion UI/service; placeholder package API |
| `ky_financial_core` | 35 | 1 | Yes | Legacy finance screens/providers and empty public barrel |

The test files in the six nested packages are scaffold-style Calculator tests, not meaningful accounting, billing, currency or ledger behavior tests. In particular, `ky_accounting/test/ky_accounting_test.dart` imports its empty public barrel and expects `Calculator`, while `ky_accounting/lib/ky_accounting.dart` is empty. This is a concrete test/API inconsistency.

## 2. Confirmed package and source-graph findings

### 2.1 Package manifests do not describe production-ready packages

- `ky_accounting/pubspec.yaml` is generated-template metadata, declares only Flutter, and does not declare the `uuid` package imported by `accounting_core/services/ledger_posting_service.dart`.
- `ky_accounting/lib/ky_accounting.dart` is empty despite the accounting model/service tree.
- `ky_financial_core/lib/ky_financial_core.dart` is empty; its manifest declares Flutter, Riverpod and intl while the legacy source surface is substantially broader.
- `ky_billing/lib/ky_billing.dart` exports only the generated Calculator placeholder; its 416 Dart files are not exposed through a deliberate package API.
- `ky_currency/lib/ky_currency.dart` exports only Calculator while the actual `currency.dart` file contains currency catalog, exchange-rate fetching, conversion state and Riverpod providers. That source imports HTTP, intl and Riverpod legacy APIs, none of which are declared by its current manifest.
- `acc_core` and `acc_gl` are identical generated Calculator packages, not implemented finance foundations or general-ledger packages.
- Package SDK constraints are inconsistent across the six manifests despite all being in one repository workspace. Descriptions, version and publication policy remain scaffold defaults.

**Decision:** Do not publish, rename or merge these packages yet. First define the canonical package boundary and derive dependencies from actual imports. Do not fix this by blindly adding every observed dependency to all six manifests.

### 2.2 Accounting draft core is not yet a ledger boundary

Inspected:
- `ky_accounting/lib/accounting/accounting_core/models/journal_entry.dart`
- `ky_accounting/lib/accounting/accounting_core/services/ledger_posting_service.dart`

Confirmed risks:
- Journal line amounts, debit/credit totals and differences use `double`.
- Balance validation uses a floating-point tolerance.
- Journal drafts do not carry explicit currency, tenant/company scope, source idempotency identity or accounting period.
- The posting service validates against a caller-provided account list and returns an in-memory `LedgerPosting`.
- The service has no persistence transaction, durable idempotency, audit/outbox, period-lock or concurrent-posting boundary.
- The `uuid` import is undeclared in the package manifest.
- The inspected model/service files are not exported by the empty public package barrel.

**Decision:** Treat this as a useful prototype/reference for domain vocabulary, not a production posting API. M2 should replace or adapt it behind exact monetary values and typed ports; preserve compatibility only where consumers are found.

### 2.3 Currency conversion is not an accounting money primitive

Inspected `ky_currency/lib/currency.dart`.

It is a UI/stateful exchange-rate conversion feature:
- Uses `double` for amount and exchange rates.
- Includes a hard-coded placeholder API key constant.
- On any fetch failure, silently substitutes fixed mock rates.
- Uses Riverpod legacy APIs and duplicates the legacy import.
- Mixes catalog, remote HTTP, conversion state and UI/provider concerns in one file.

**Decision:** Separate currency metadata, exact monetary amount and FX quote/rate contracts from an optional exchange-rate provider/UI adapter. A failed FX request must be visible as unavailable/stale; it must not silently turn mock rates into authoritative financial data.

### 2.4 Syirkah report is a standalone presentation tool

Inspected `financial_closing/syirkah.dart`.

It owns `main()`, `MaterialApp`, form/report state, PDF/DOCX export and sharing in one file. Report totals, financial items and profit-share values use `double`.

**Decision:** Preserve Syirkah as a specialized accounting policy/report contribution. Extract its business rules and typed inputs separately from the app entry point and document-export adapter. Do not fold its profit-allocation policy into generic GL behavior without explicit policy contracts.

## 3. Confirmed host and consumer surfaces

| Consumer/surface | Evidence | Finding and migration consequence |
|---|---|---|
| Alhambra host app | `alhambra/pubspec.yaml` | Declares plugin API/runtime, SDK and platform dependencies, but none of the six Finance packages as path dependencies. This is evidence that those packages are not directly wired into this host manifest, not proof that no runtime/plugin integration exists. |
| Alhambra domain plugin injection | `alhambra/lib/providers/module_manager_provider.dart` | The default `injectedDomainPluginPacksProvider` returns an empty list. Finance must be added through the existing plugin contribution seam, not hard-wired into the host or a parallel manager. |
| Project Management | `modules/project/ky_project_management/pubspec.yaml` | Depends on `ky_project_core`, not Finance. This preserves Project-only composition. |
| Project finance model | `project/models/project_finance_ledger.dart` and `project/data/project_finance_ledger_repository.dart` | Contains budget, expense, petty-cash, approval and reconciliation demo records; authoritative amounts use `double`. It is a project-owned demo/read model, not a Finance ledger integration. Migrate later through project-finance ports and exact Money values without making Project depend on Finance by default. |
| POS payment | `modules/commerce/point_of_sales/payment/models/payment.dart` | POS owns a local payment record with `double amount`; this is a tender/UI model, not a durable financial posting. Preserve POS checkout independence and connect completed payment events through a host adapter. |
| Commerce order | `modules/commerce/order/order.dart` | Order total uses `double`; order/payment method are Commerce contracts. They should not be replaced by Finance entities; introduce explicit amount/currency and settlement references at the integration boundary. |
| Commerce checkout | `modules/commerce/checkout/models/payment_selection.dart` | Payment selection and external-channel settlement references are checkout policy. Keep provider selection outside accounting ledger ownership. |
| Legacy design-system registration | `design_system/components/register_modules.dart` | Legacy module registration imports `accounting/accounting_module.dart` and `syirkah/syirkah_module.dart`. The current tracked tree does not contain the referenced `design_system/components/accounting/accounting_module.dart` path. Treat this as a stale legacy registration/build-risk candidate; verify workspace/build ownership before deleting or repairing it. |

### Integration direction

- Project budgets, cost attribution and petty cash remain Project-owned workflows. Finance may provide accounting commands/read models through optional adapters.
- POS owns checkout/tender/cash-session interaction. Finance owns accounting postings and treasury reconciliation when selected by the host.
- Commerce owns orders/invoices as commercial source documents; Finance owns AR, settlement accounting and GL where enabled.
- Currency conversion is an FX quote/provider concern. Exact Money/Currency value semantics must be shared and independent of Flutter.
- The Alhambra host chooses whether to compose Finance. Finance must not become a mandatory dependency of Project, Commerce or POS.

## 4. Ownership disposition matrix

| Existing area | Disposition | Gate |
|---|---|---|
| `ky_accounting/accounting_core` | **Adapt / migrate** toward canonical Accounting domain | Exact Money, tenant/company/period scope, immutable journal, posting ports and tests first |
| `accounting/**` | **Keep temporarily; compare and migrate** | Trace legacy screens, provider registrations, routes and persisted keys |
| `ky_financial_core/**` | **Split by ownership; deprecate facade later** | File-level classification of AP/AR, bank, asset, tax, budget, journal and reports |
| `billing/**`, `ky_billing/**` | **Keep temporarily; consolidate by lifecycle** | Trace invoice IDs/statuses, local persistence, routes and payment callbacks |
| `cash/**` | **Migrate to Treasury/Cash** | Preserve cashbook records and reconciliation semantics |
| `ewallet/**` | **Reclassify; do not equate with payments** | Establish stored-value liability, customer ownership, ledger and redemption lifecycle |
| `financial_closing/**` | **Split Accounting close and Syirkah report pack** | Preserve report fields/export formats and policy semantics |
| `inventory/**` | **Move ownership to Inventory/Supply Chain** | Trace stock IDs, warehouse keys, valuation links and consumer imports |
| `ky_currency/**` | **Split shared currency primitives from FX adapter/UI** | Define ISO currency metadata, precision, rate source, timestamp and rounding policy |
| `acc_core`, `acc_gl` | **Retire only after consumer proof** | Confirm no imports, package references, CI jobs or external downstream consumers |

No source file is approved for deletion by this M1 report.

## 5. Persisted-data and compatibility gaps

The inspected source surfaces do not establish a complete persistence inventory. Before any move/delete, the checkout-backed audit must enumerate:
- ObjectBox/Hive/SQLite/SharedPreferences keys and model registrations.
- JSON keys, enum spellings, date/time interpretation and currency precision.
- Invoice, bill, journal, payment, cashbook, wallet and stock identifiers.
- Existing exports/backups and import formats.
- Deep links, route names, provider registrations and generated code.
- External consumers importing nested package paths or legacy relative paths.

Compatibility migration should use explicit adapters and dual-read/controlled backfill only where required. Never silently reinterpret old `double` values or change persisted enum/string values.

## 6. Audit limitations — important

- GitHub recursive tree inventory and targeted source reads were available.
- GitHub code search returned zero matches with `incomplete_results=true` for package-name searches; this is not valid evidence of no consumers.
- A local checkout could not be obtained in this execution environment. Therefore repository-wide `rg`/Dart analyzer scans, route/provider/persistence searches, generated-code inspection and package tests were not run.
- The selected host/consumer files above are confirmed observations, not a complete reference graph.
- No formatter, analyzer or test command is claimed as passed.

**Required next gate:** run a checkout-backed scan across the complete repository (including all Dart files and non-Dart manifests) for package imports, relative imports, exports, `part` directives, class/symbol references, routes, provider registration, serialization/persistence keys and test usage. Produce a machine-readable edge list plus per-file disposition before M2 changes source code.

## 7. M1 acceptance status

| Criterion | Status |
|---|---|
| Current Finance tree/package inventory | Complete for current recursive tree |
| Nested package manifests, barrels and scaffold tests | Inspected |
| Accounting posting prototype and currency/Syirkah risks | Inspected |
| Selected Project/POS/Commerce/host consumers | Inspected |
| Complete repository-wide import/reference graph | **Blocked — checkout-backed scan required** |
| Persisted-data, route and provider migration inventory | **Blocked — checkout-backed scan required** |
| Formatter/analyzer/package tests | Not run — no local checkout/SDK |
| Source migration/deletion | Not performed; intentionally gated |

M1 is therefore an evidence-bearing partial audit, not a claim that every consumer has been found. M2 must not start destructive migration until the remaining graph and persisted-data gates are closed.
