# Finance family source and package map — M1-N

## Purpose and evidence boundary

This milestone records a fresh source-tree inventory after the Finance family/foundation boundary decision. It classifies the current paths and package shells so subsequent implementation work is assigned to the right owner.

- Repository: `andalus-ai/alhambra`
- Base tree: `d6372794a11d13bc1f3e14fac75464e75c6744f5` (main at inventory time)
- Scope: all paths under `modules/finance/`
- Tree result: 1,232 entries; recursive tree was complete (`truncated: false`).
- Counts below are source-tree counts, not LOC, quality, test coverage, adoption or runtime usage.

This is not a complete import/export/provider/route/persistence consumer graph. GitHub code search returned no matches for the tested package/import identifiers in this repository; that result is **not evidence of zero consumers** because code-search indexing/coverage is not established. Existing scanner and manual audits remain authoritative for their bounded scopes. Do not move or delete source based on this document alone.

## Package and source inventory

| Path | Current evidence | Classification and direction |
|---|---|---|
| `ky_money/` | 5 Dart files; deliberate `ky_money.dart` barrel exports CurrencyCode, Money and rounding contracts; manifest is pure Dart with no Flutter/runtime dependencies. | **Canonical shared primitive.** Keep narrow and Flutter-independent. No legacy consumer migration is established by this inventory. |
| `ky_accounting/` | 558 Dart files across lib/test; barrel exports LedgerPosting and the posting transaction port; manifest currently declares only Flutter despite the broad source tree. | **Primary Accounting consolidation candidate, not yet a clean distributable SDK.** Keep as the source candidate while dependency, host-service, public API and UI/domain boundaries are audited. |
| `ky_accounting_sqlite/` | 3 Dart files; deliberate barrel; depends by path on `ky_accounting` and on `sqlite3`; `publish_to: none`. | **Optional persistence adapter candidate.** Keep outside domain ownership. Its presence does not prove production durability, multi-host support, tenant isolation or backup/recovery guarantees. |
| `ky_billing/` | 416 Dart files across lib/test, but the root barrel is still the generated Calculator example and the manifest is starter Flutter scaffolding. | **Large Billing source/UI candidate, not a ready package.** Do not mistake source volume for a stable public API or SDK. Harvest and classify by domain ownership and consumers before consolidation. |
| `billing/` | 2 Dart source files; no package manifest. | **Legacy Billing source.** Trace consumers and persisted shapes before moving or retiring. |
| `ky_financial_core/` | 35 Dart files; broad AP/AR, invoice, journal, payment, bank, budget, tax and reporting-like sources; root barrel is empty; manifest depends on Flutter, Riverpod and intl. | **Mixed legacy application/provider area, not a shared Finance foundation.** Split by verified capability ownership; keep UI/state/provider dependencies out of domain contracts. |
| `ky_currency/` | 3 Dart files; root barrel is a generated Calculator example; starter Flutter manifest. | **Legacy currency/conversion source.** Separate currency metadata/reference data, FX quote/conversion, formatting and UI/network adapters. Do not make it a dependency of `ky_money`. |
| `accounting/` | 15 Dart files in GL and financial-statement areas; no package manifest. | **Legacy Accounting presentation/read-model source.** Consolidate under Accounting only after route/provider/export and data consumers are traced. |
| `cash/` | 9 Dart files across models/screens/states/utils/widgets; no package manifest. | **Legacy cash-management presentation/source.** Audit as Treasury/Cash; do not create a second ledger. |
| `ewallet/` | 1 Dart file; no package manifest. | **Minimal Wallet/stored-value source.** Establish liability and funds-flow semantics before expanding or merging with payment execution. |
| `financial_closing/` | 2 Dart files; no package manifest. | **Legacy close/report source.** Separate close orchestration, Accounting-owned ledger period state and Reporting-owned outputs. |
| `inventory/` | 27 Dart files across models/screens/states/utils; no package manifest. | **Ownership migration source.** Inventory/Supply Chain owns stock, products, warehouses and movements; Finance consumes approved valuation facts. |
| `acc_core/`, `acc_gl/` | Each has 2 Dart files and a generated Calculator example barrel; starter manifests. | **Placeholder packages.** Not Accounting Core or General Ledger implementations; do not publish or use as canonical dependencies. |

### Important package-shell findings

1. A manifest and a barrel are not proof of a deliberate package API. `ky_billing`, `ky_currency`, `acc_core` and `acc_gl` still expose generated Calculator examples; `ky_financial_core` has an empty barrel.
2. The `ky_accounting` barrel is intentionally narrow, but its manifest currently does not declare the full dependency surface suggested by the source tree. The earlier posting/persistence audits document unresolved host imports and runtime boundaries. Resolve direct dependencies from actual imports before package validation.
3. `ky_accounting_sqlite` is a distinct adapter package and should remain optional. Do not make SQLite a dependency of Accounting domain/application contracts.
4. The large `ky_accounting` and `ky_billing` source counts include presentation and test code. They are not measures of domain completeness, test quality or production readiness.
5. Legacy folders without manifests are source areas, not independently installable packages.

## Ownership and composition map

| Capability | Canonical responsibility | Current source candidates | Next boundary |
|---|---|---|---|
| Money | Exact monetary values, currency-code value semantics and explicit rounding | `ky_money/` | Add focused consumers only after exact-money migration contracts and compatibility fixtures are ready. |
| Accounting | Chart of accounts, journals, ledger, posting, reversals and ledger-period controls | `ky_accounting/`, `accounting/`, selected `ky_financial_core/` sources | Keep one Accounting owner; UI and adapters remain optional. Continue durable posting and hydration gates. |
| Billing | Invoice documents, lifecycle and billing policy | `ky_billing/`, `billing/`, selected `ky_financial_core/` sources | Define a deliberate public API and separate invoice lifecycle from AR balances, payment execution and presentation. |
| AR / AP | Receivable balances/allocations/collection; payable obligations/settlement | `ky_financial_core/` and selected `ky_billing/` sources | Do not split packages merely for folder symmetry; extract when independent consumers and lifecycle are evidenced. |
| Treasury / Cash | Cash and bank positions, reconciliation and cash controls | `cash/`, selected `ky_financial_core/` sources | Keep cash operations distinct from ledger posting and payment-provider execution. |
| Wallet | Stored-value lifecycle and liability | `ewallet/` | Establish liability, redemption, refund, reconciliation and scope contracts. |
| Tax | Jurisdiction-specific tax policy, calculation and returns | selected `ky_financial_core/` sources | Separate tax policy from generic Money and invoice primitives. |
| Budgeting | Budgets, forecasts and cost controls | selected `ky_financial_core/` sources | Project owns operational attribution; Finance owns accounting treatment. |
| Closing / Reporting | Close orchestration; report definitions/mappings/disclosures | `financial_closing/`, `accounting/`, selected `ky_financial_core/` sources | Accounting owns ledger close state; Reporting owns governed report outputs. |
| Inventory | Stock, products, warehouses and movements | `inventory/` (legacy path only) | Move ownership to Inventory/Supply Chain only after consumer and persisted-data trace. |

Products compose only the capabilities they need. POS-only, Commerce-only and Project-only products must not acquire Finance transitively. Reuse the existing Alhambra plugin API/runtime/host; do not introduce a second module manager.

## Dependency and migration rules

- Shared primitives depend on no Finance capability. Capabilities depend inward on stable shared contracts, not sibling private implementation.
- Use versioned public contracts, immutable DTOs, host-injected ports, events or read models for cross-capability collaboration. Avoid mutual package dependencies.
- Domain/application contracts must not import Flutter, Riverpod, routing, database engines, payment SDKs or UI/export packages.
- Keep persistence, provider and presentation adapters optional. A local SQLite adapter does not become the default storage contract for all products.
- Before moving or deleting any source, trace imports, exports, `part` directives, routes/deep links, Riverpod registrations, generated code, persisted JSON/DB keys, enum values, IDs, backups, migrations, tests and downstream consumers.
- Preserve compatibility facades and legacy readers until source and data migration are verified. Never infer currency, scale or rounding when migrating legacy numeric amounts.
- A capability README describes its own ownership, entry points, dependencies, adoption and readiness. The Finance family README remains the family-level policy/index; milestone evidence stays in this document area.
- Delegated work must have capability-owned path scopes. Shared family docs and public contracts need one designated owner/reviewer; agents should not rewrite the family README to document a local feature.

## Validation and remaining unknowns

- Recursive repository tree inventory completed without truncation.
- Inspected all Finance package manifests and root public barrels for the package candidates listed above.
- Compared source-tree counts and directory structure across the Finance family.
- GitHub code search for `ky_accounting`, `ky_billing`, `ky_money`, `LocalPostedLedgerRepository` and `package:ky_financial_core` returned no results. Search coverage is unverified, so the import/export/route/provider consumer graph remains **incomplete**.
- No Dart/Flutter formatter, analyzer, unit test, integration test or runtime adapter test was run for this documentation-only milestone.
- No source, manifest, route, provider, persisted record or directory was moved, renamed or deleted.

The next implementation gate is a reproducible source-graph and consumer audit using local repository checkout/CI artifacts, followed by capability-by-capability package API and dependency repairs. Do not mass-move `ky_accounting`, `ky_billing` or legacy paths until that graph and persisted-data compatibility are complete.
