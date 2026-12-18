# Finance Module Inventory and Consolidation Baseline (M0)

**Status:** Audit baseline; no finance source files moved, deleted, or behaviorally changed.  
**Repository:** `andalus-ai/alhambra`  
**Audited ref:** `main` at `e14538e28dbbbc134f07a101471c09b94848b6e1`  
**Scope:** `modules/finance/**`

## Objective

Make Finance a cohesive, independently selectable capability for Finance-only, POS, Commerce, Project and enterprise hosts. Finance owns financial truth; other capabilities integrate through explicit contracts and host adapters. This milestone is inventory-first: matching hashes and package manifests do not prove semantic equivalence or safe deletion.

## Current inventory

The finance tree contains **12 top-level module families**, **6 nested Dart/Flutter package manifests**, and **1,088 tracked Dart/YAML/Markdown paths** in the recursive tree.

| Family | Current shape observed | Initial ownership assessment |
|---|---|---|
| `acc_core` | Nested package; generated Calculator placeholder | Not a canonical finance core |
| `acc_gl` | Nested package; same Calculator placeholder as `acc_core` | Placeholder; consumer audit required |
| `accounting` | Legacy statements, GL tables, ledger models/providers | Accounting UI/read-model legacy; overlaps `ky_accounting` |
| `billing` | Legacy billing source and minimal status artifact | Billing/invoicing UI; overlaps `ky_billing` and AR/AP |
| `cash` | Cash-flow screens, transaction model, providers/forms | Cashbook UI; overlaps accounting income/expense |
| `ewallet` | Minimal source tree and status artifact | Wallet ownership unclear; distinguish stored value from payment execution |
| `financial_closing` | Closing report and standalone Syirkah report app | Period close belongs to Accounting; Syirkah is a specialized finance pack |
| `inventory` | Product/warehouse/movement screens and providers | Ownership conflict: Inventory/Supply Chain, not Finance |
| `ky_accounting` | Large package with legacy screens and newer `accounting_core` models/services | Strongest accounting candidate; empty public barrel and manifest drift |
| `ky_billing` | Nested package with Calculator placeholder and legacy billing tree | Placeholder package; legacy consumers need tracing |
| `ky_currency` | Nested package with Calculator placeholder and legacy currency UI | Placeholder package; currency contract not established |
| `ky_financial_core` | Broad legacy finance UI/providers: AP, AR, journal, payment, tax, budget, bank, assets, trial balance | Large legacy finance app surface; empty barrel and overlap with other families |

### Verified duplicate and placeholder evidence

- `acc_core/lib/acc_core.dart`, `acc_gl/lib/acc_gl.dart`, `ky_billing/lib/ky_billing.dart`, and `ky_currency/lib/ky_currency.dart` have identical Calculator placeholder content.
- Six nested packages share identical generated README, CHANGELOG and analysis-options files. These are scaffold metadata, not domain duplication.
- `ky_accounting/lib/ky_accounting.dart` and `ky_financial_core/lib/ky_financial_core.dart` are empty public entry points; the legacy `ky_financial_core` AR barrel is also empty.
- The financial-statement dummy file is duplicated between `accounting` and `ky_accounting`; a GL transaction dummy file is duplicated between those families.
- Empty `status` artifacts recur in billing, ewallet, financial_closing and ky_billing. They are not a shared status domain.
- `ky_accounting` contains a typed journal draft and posting-validation/service layer, while `accounting/gl` and `ky_financial_core` retain older ledger and journal representations. Semantics and consumers must be compared before consolidation.

## Important implementation risks

1. **Money precision:** `JournalLineDraft.amount` and journal totals use `double`; authoritative financial arithmetic must use exact decimal/minor-unit values and explicit currency.
2. **Posting boundary:** `LedgerPostingService.post` validates and constructs an in-memory posting. It does not establish durable atomic posting, idempotency, period locking, audit persistence or concurrency safety.
3. **Validation:** inspected posting code checks account existence/activity and a floating-point tolerance, but does not establish tenant/company scope, period state, account normal-side constraints or duplicate-source prevention.
4. **Public API:** newer package barrels are empty while substantial code sits behind internal paths. Consumers may import internals directly.
5. **Manifest drift:** generated package manifests are placeholder-like and do not consistently declare dependencies implied by the source tree. Derive dependencies from imports and intended boundaries.
6. **Domain leakage:** Finance's `inventory` family owns product, warehouse, stock movement and inventory screens. Inventory/Supply Chain must own stock operations; Finance consumes approved valuation events.
7. **Overlapping workflows:** billing, AR/AP, cashbook, wallet, payments, journal posting and period close appear across multiple families. Establish canonical owners and integration contracts.
8. **Standalone app coupling:** `financial_closing/syirkah.dart` contains its own `main()`, MaterialApp, report state and PDF/document export. Keep Syirkah policy explicit and its UI separate from accounting system-of-record behavior.

## Target capability map

| Capability | Canonical owner | Integration |
|---|---|---|
| Money, currency and exact arithmetic | Finance foundation | Shared by monetary capabilities |
| Chart of accounts, journal and GL | Accounting | Source adapters from Commerce, Project, Payroll and Inventory |
| Accounts receivable/payable | Finance sub-capabilities | Billing, Procurement and Commerce |
| Invoicing/billing | Billing | Commerce/Project issue source documents; Finance owns settlement/accounting |
| Payment orchestration | Payment capability/host adapter | Providers, POS and Commerce; no duplicate ledger posting |
| Cash/bank accounts and reconciliation | Treasury/Cash Management | POS cash sessions and bank feeds |
| Wallet/stored value | Wallet capability | Separate from cashbook, GL and payment execution |
| Budgeting/forecasting/cost centres | Finance planning | Project/workforce cost attribution |
| Tax | Tax capability | Jurisdiction-specific policies/adapters |
| Period close and statements | Accounting | Syirkah and statutory reporting packs |
| Inventory quantities/movements | Inventory/Supply Chain | Finance consumes approved valuation events |
| Syirkah profit allocation | Specialized finance domain pack | Generic ledger through explicit accounting policy |

Finance remains optional. Project-only must not transitively require Finance; Project + Finance connects through injected contracts. POS/Commerce must not own another ledger, wallet, billing engine or money implementation.

## Staged plan

### M0 — Inventory and guardrails (this change)
- Record module map, ownership, exact duplicate evidence and safety constraints.
- Add finance-specific `AGENTS.md`.
- Make no source moves or deletions.

### M1 — Source graph and consumer audit

- Initial source evidence is recorded in [M1 source and consumer audit](capabilities/finance/M1_SOURCE_AND_CONSUMER_AUDIT.md). This is partial: the full repository-wide import/route/provider/persistence consumer graph and per-file matrix remain required.
- Run the repository dependency graph scanner on `modules/finance`; retain JSON/Markdown evidence.
- Trace imports, exports, `part` declarations, routes, Riverpod registrations, app entry points, generated files, persisted keys and tests across the repository.
- Inspect all six manifests, public barrels, READMEs and consumers.
- Classify files as canonical domain, application/UI, adapter, legacy facade, placeholder, generated artifact or domain leakage.
- Produce a per-file keep/migrate/forward/deprecate/retire matrix. No deletion based only on hashes.

### M2 — Canonical Finance Core and public API
- Establish Flutter-independent Money/Currency, exact amount arithmetic, identifiers, tenant/company scope and typed accounting contracts.
- Recover deliberate public barrels and accurate package manifests.
- Establish immutable journal drafts/postings, balanced-entry invariants and explicit validation.
- Add compatibility exports/adapters for existing import paths.

### M3 — Ledger durability and accounting workflows
- Introduce host-injected persistence/transaction ports, idempotency/source references, audit and outbox boundaries.
- Add account/period/company validation, reversal/correction semantics, concurrency and replay tests.
- Consolidate GL, trial balance, statements and period close around the canonical ledger.

### M4 — Sub-capability extraction
- Separate AR/AP, Billing, Treasury/Cash, Wallet, Tax and Budgeting only where lifecycle and independent adoption justify it.
- Keep payment execution and UI integrations as optional adapters.
- Move inventory ownership out of Finance through compatibility adapters and staged consumer migration.

### M5 — Plugin and product composition
- Reuse Alhambra's existing plugin API/runtime/host; do not add a parallel module manager.
- Define Finance capability IDs, manifests, injected read/command ports and navigation contributions.
- Verify Finance-only and Project + Finance hosts, plus POS/Commerce integration without mandatory Finance UI.
- Add package release/CI policy after package boundaries and SDK constraints are real.

## Acceptance and safety gates

- No financial source deletion until imports/exports/routes/providers/persistence/serialization and downstream consumers are traced.
- No floating-point arithmetic for authoritative persisted financial amounts.
- Posted entries are immutable; corrections use reversal/adjustment semantics.
- Posting is atomic, idempotent under stable source identity, tenant/company scoped and auditable.
- Missing trusted scope, authorization, period state or required audit persistence fails closed.
- Finance is independently selectable; unrelated capabilities do not acquire mandatory Finance dependencies.
- Each migrated package passes formatter, analyzer, unit/API tests and host-composition tests on the supported SDK.
- Report exact commands and outcomes; never claim checks ran when the checkout/SDK is unavailable.

## M0 validation

- Inspected the recursive finance tree at the audited `main` ref.
- Counted 12 top-level families, 6 nested package manifests and 1,088 tracked Dart/YAML/Markdown paths.
- Compared Git blob SHAs for exact-content groups; semantic duplication remains unproven.
- Read module/root guidance, package manifests, selected barrels, journal model/posting service, cash transaction model and Syirkah entry point.
- Formatter/analyzer/tests were not run: documentation-only milestone.


## Follow-up audit milestones

- [M1c — Persistence and compatibility audit](capabilities/finance/M1_PERSISTENCE_COMPATIBILITY_AUDIT.md) defines the serialization, storage, migration and historical-data review required before any Finance source retirement.
