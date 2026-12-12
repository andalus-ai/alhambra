# Finance M1 — source and consumer audit (initial evidence)

**Status:** Partial source audit; repository-wide consumer graph is not yet complete.  
**Audited source:** `main` as inspected on 2026-12-12.  
**Scope:** `modules/finance/**`, package manifests, public entry points and selected accounting/billing implementation files.  
**Safety:** No Finance source files, package manifests or runtime behavior were changed.

## Executive result

The source tree is materially larger and more application-oriented than the package names imply. The recursive repository tree contains 1,195 paths under `modules/finance/` across 12 top-level families:

| Family | Paths | Initial classification |
|---|---:|---|
| `ky_accounting` | 586 | Large mixed accounting application; strongest accounting-domain candidate |
| `ky_billing` | 433 | Large billing application/presentation contribution with repositories and workflow models |
| `ky_financial_core` | 53 | Legacy Finance UI and providers |
| `inventory` | 33 | Inventory domain leakage; ownership belongs to Inventory/Supply Chain |
| `accounting` | 22 | Legacy GL, ledger and financial-statement UI/read models |
| `cash` | 16 | Cashbook/cash-flow UI and providers |
| `ky_currency` | 13 | Placeholder package plus currency source |
| `acc_core` | 12 | Generated package scaffold; not Finance Core |
| `acc_gl` | 12 | Generated package scaffold; not General Ledger |
| `financial_closing` | 5 | Closing and Syirkah presentation/application source |
| `billing` | 5 | Legacy billing source |
| `ewallet` | 4 | Small legacy wallet area |

Counts are repository-tree paths, not Dart LOC or independently deployable features.

## Verified implementation evidence

### Accounting — `ky_accounting`

Inspected:
- `lib/accounting/accounting_core/models/journal_entry.dart`
- `lib/accounting/accounting_core/models/ledger_posting.dart`
- `lib/accounting/accounting_core/services/ledger_posting_service.dart`
- `lib/accounting/accounting_core/services/chart_of_accounts_validator.dart`
- `pubspec.yaml` and `lib/ky_accounting.dart`

Findings:
1. The accounting-core implementation is real source, not a placeholder: typed journal drafts, posting records, account validation, payable/receivable journal factories and legacy adapters exist.
2. The package public entry point `lib/ky_accounting.dart` is empty. The internal accounting implementation therefore has no deliberate stable package API at that entry point.
3. Journal amounts and debit/credit totals use Dart `double`; balancing uses a configurable floating tolerance. This is not acceptable for authoritative financial arithmetic.
4. `LedgerPostingService.post` validates and constructs an in-memory `LedgerPosting`. The inspected implementation does not persist ledger rows or atomically commit idempotency, audit, outbox, tenant/company scope or period-lock state.
5. The inspected service imports `package:uuid/uuid.dart`, but the package manifest inspected declares only Flutter. This is direct evidence of manifest/dependency drift; a complete import-derived dependency inventory remains outstanding.
6. The journal draft is a mutable object graph at collection boundaries: its `lines` input is retained directly. Immutability should be established before it becomes a public contract.
7. JSON enum parsing defaults unknown/missing values to debit/manual-adjustment. That compatibility behavior needs explicit versioning/error policy before persisted formats are treated as stable.

**Disposition:** Keep the accounting-core implementation as the leading canonicalization candidate. Do not move or delete its surrounding legacy UI yet. First establish exact-money contracts, immutable DTOs, durable posting ports and compatibility exports.

### Billing — `ky_billing`

Inspected:
- `lib/billing/billing.dart`
- `lib/billing/models/billing_invoice.dart`
- `lib/billing/repositories/billing_invoice_create_repository.dart`
- `lib/billing/repositories/billing_invoice_issue_outbox_repository.dart`
- `pubspec.yaml` and `lib/ky_billing.dart`

Findings:
1. The package is not merely a Calculator placeholder: it contains a large billing application surface, including invoice, collection, tenant, business-domain, diagnostics, route, repository, provider and outbox types.
2. `lib/billing/billing.dart` is a broad Flutter/Riverpod-facing barrel exporting a large portion of that application surface. The top-level `lib/ky_billing.dart` remains the generated Calculator placeholder, so the intended public API is ambiguous.
3. The inspected manifest declares Flutter but not Riverpod, while `billing.dart` imports `flutter_riverpod`. This is another concrete manifest/dependency mismatch.
4. `BillingInvoice.amount` is a `double` and has no currency field in the inspected model. It cannot be treated as an authoritative monetary invoice contract.
5. The inspected invoice-create repository is explicitly a demo implementation: it waits, creates a timestamp-derived ID and returns an in-memory pending invoice.
6. The outbox repository contract is useful, but the inspected concrete implementation is in-memory. Its tenant filter treats a null or empty tenant ID as unscoped, so it must not be mistaken for an authorization boundary or durable multi-tenant store.

**Disposition:** Preserve the billing workflow and presentation source while separating invoice/receivable domain contracts from UI/providers. Replace demo and in-memory implementations only behind explicit host-injected ports and tests. Do not consolidate billing into AR merely because both handle receivables.

### Other families

- `ky_financial_core` has an empty top-level barrel and a Flutter/Riverpod-heavy collection of AP, AR, journal, payment, tax, budget, bank, asset, vendor, customer and trial-balance sources. It is not a Flutter-independent financial core.
- `accounting/` contains legacy GL/ledger and financial-statement UI/read models. It overlaps the accounting concern in `ky_accounting`; overlap is not proof of identical behavior.
- `inventory/` contains product, warehouse, stock movement and stocktaking models/screens/providers. This is an ownership boundary violation, not a reason to make Inventory depend on Finance.
- `cash/` owns cashbook/cash-flow presentation and transaction state. Keep cash management distinct from the general ledger and payment execution.
- `financial_closing/` contains closing/reporting and Syirkah presentation. Period-close policy belongs to Accounting; Syirkah remains a specialized policy/domain pack.
- `acc_core`, `acc_gl`, `ky_currency` and the root `ky_billing`/ `ky_currency` entry points include generated Calculator/scaffold content. Do not publish these as real capabilities.

## Initial disposition matrix

| Area | Keep | Migrate / extract | Forward / compatibility | Deprecate / retire |
|---|---|---|---|---|
| `ky_accounting/accounting_core` | Domain behavior as candidate | Exact money, immutable contracts, durable posting ports | Preserve existing internal import paths while public API is introduced | Retire old models only after serialized/API consumer migration |
| `ky_accounting` screens/providers | Existing behavior during migration | Presentation contributions and host-injected read/command ports | Route and provider adapters where needed | Legacy screens only after route and consumer inventory |
| `ky_billing` billing workflows | Invoice/collection/tenant behavior | Domain contracts separated from Flutter/Riverpod presentation | Keep current `billing.dart` as compatibility facade | Calculator root entry point after public API migration |
| `ky_financial_core` | Unique behavior until mapped | Split AP/AR, Treasury, Tax, Budget, Asset integration by canonical owner | Facades for old import paths | Duplicate UI/models after consumer and persistence migration |
| `accounting/` | Unique reports/read models until mapped | GL/statement views to Accounting presentation | Compatibility exports to canonical Accounting API | Dummy/duplicate files only after exact consumer trace |
| `inventory/` | No Finance ownership claim | Inventory/Supply Chain capability | Host adapters for valuation facts | Finance-owned stock models/screens after consumers migrate |
| `cash/`, `ewallet/`, `financial_closing/` | Unique cash, wallet and Syirkah behavior | Treasury, stored-value and close/report contracts | Existing routes/providers during transition | Legacy shells only after state and persisted-data migration |
| `acc_core/`, `acc_gl/`, `ky_currency/` | No domain behavior established from scaffolds | Replace only with deliberate packages/contracts | Temporary imports only if real consumers are found | Generated Calculator scaffolds after repository-wide consumer check |

This is a family-level disposition, not a per-file deletion authorization.

## Consumer graph — evidence gap

A complete consumer graph is **not** established by this report. The available GitHub code-search integration returned no indexed matches for the package import identifiers searched, so those empty results are not treated as evidence that no consumers exist. The repository tree and selected source files cannot reveal all:
- direct/relative imports, exports and `part` relationships;
- route names, deep links and app composition registrations;
- Riverpod provider overrides/registrations;
- generated code and build_runner inputs;
- serialized JSON/database keys, backup formats and migrations;
- package path dependencies and downstream repositories/apps.

Before any source movement or retirement, run a checkout-backed repository scan and inspect each result. Record the exact ref and generated artifacts. A complete M1 must attach the resulting import/export, route/provider, persistence and test consumer graph plus a per-file disposition matrix.

## Next engineering sequence

1. **M1a — reproducible source graph:** generate import/export/part and pubspec dependency edges across the whole repository, not only `modules/finance`.
2. **M1b — runtime consumers:** trace routes, app entry points, provider registration/overrides, plugin composition and tests.
3. **M1c — persistence compatibility:** inventory JSON keys, enum values, database keys, backups, generated files and migration paths.
4. **M1d — per-file disposition:** assign canonical owner and keep/migrate/forward/deprecate/retire action to every Finance source file.
5. **M2 — canonical Accounting API:** only after M1 evidence, introduce exact money, immutable contracts, deliberate barrels and durable host ports.

## Validation performed

- Inspected the recursive GitHub repository tree and counted Finance paths by top-level family.
- Read the root, modules and Finance `AGENTS.md` rules.
- Read the selected package manifests, public entry points, accounting journal/posting/validation files and billing invoice/repository/barrel files listed above.
- Attempted repository-scoped code searches for package import identifiers and key accounting symbols. The integration returned no indexed matches; this is recorded as an evidence gap, not as a clean consumer scan.
- No checkout-backed analyzer, tests, route/provider scan, persistence scan or generated-code scan was run.
- No source code, manifests, persisted formats or runtime behavior were modified.
