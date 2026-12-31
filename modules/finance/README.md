# Finance module family

`modules/finance/` is the **organizational family for financial capabilities**. It is not a single package, runtime, plugin, dependency or deployable Finance application.

The family may contain independently owned capabilities, shared financial primitives, optional adapters and legacy migration sources. A product selects and composes only the capabilities it needs.

## Architecture at a glance

```text
modules/finance/                     # family / discovery boundary only
  ky_money/                          # exact Money value contract
  alhambra_finance_cash/              # reusable Cash domain and persistence ports
  alhambra_finance_cash_application/  # host authorization and application orchestration
  alhambra_finance_cash_sqlite/       # optional SQLite persistence adapter
  alhambra_accounting/                # neutral Flutter-independent Accounting contracts
  alhambra_accounting_sqlite/         # optional neutral SQLite adapter for Accounting
  wallet/                            # exact-money wallet account/transaction contracts
  ky_currency/                       # legacy currency/FX source; migration candidate
  accounting/                         # legacy Accounting UI/source
  ky_accounting/                     # Accounting consolidation candidate
  billing/                            # legacy Billing source
  ky_billing/                         # Billing consolidation candidate
  cash/                               # legacy Treasury/Cash source; financial owner
  ky_cashier/                         # legacy cashier prototype; migration source only
  ewallet/                            # stored-value/wallet source
  financial_closing/                  # legacy close/report source
  inventory/                          # ownership migration source; Inventory owns stock
  ...                                 # optional capability packages and adapters
```

This is a logical map, not a mandate to preserve every legacy folder or create a package for every capability. Reorganize incrementally when ownership, dependency direction and migration evidence are clear.

## Billing lifecycle

Billing is Finance-owned. Commerce remains the source owner for Product, Cart, Checkout and Order; Billing consumes versioned, immutable billable-source evidence. Draft creation, revision and approval are separate from invoice issuance and accounting posting. See [Billing capability contracts](../../Docs/capabilities/finance/README.md).

## Capability classification

| Layer | Responsibility | Examples |
|---|---|---|
| Family | Navigation, classification, family-wide rules | `modules/finance/` |
| Shared primitives | Small, stable, Flutter-independent financial value/contracts | `ky_money`; future shared contracts only when proven |
| Capabilities | Domain behavior, policies, APIs, workflows and owned records | Accounting, Billing, AR, AP, Tax, Treasury, Budgeting, Reporting, Closing, Wallet |
| Adapters | Technology/provider integration | SQLite, server database, payment provider, export/storage |
| Composition | Select and connect capabilities for a product | Host configuration, vertical/product profile |

A directory or `pubspec.yaml` does not prove package readiness, independent releaseability or plugin conformance.

## Finance Foundation policy

There is **no monolithic Finance Foundation package**. Reuse the smallest stable owner:

- `ky_money` owns exact Money, currency-code value semantics and explicit rounding.
- `alhambra_accounting` owns only proven product-neutral, Flutter-independent Accounting contracts; it must not become a catch-all Finance foundation.
- `wallet` owns wallet account read models and posted transaction contracts over `ky_money`. Payment methods, provider attempts and payment execution remain Payment-owned; ledger posting and durable balance authority remain trusted Finance services. It stays Flutter-independent and owns no currency catalog, FX provider, ledger, invoice, tax, persistence, tenant authorization or UI.
- Currency catalog and currency metadata are reference-data concerns. Keep provider/network/UI implementations outside value primitives.
- FX quotes and conversion policies belong to an explicit FX capability or narrow contract package if multiple consumers require them. Do not make FX mandatory for Money.
- Fiscal calendars, financial dimensions and legal-entity scope may become shared contracts only after multiple real capability consumers and semantic agreement are demonstrated. Do not pre-emptively centralize domain models.
- Accounting owns journal, chart of accounts, ledger, posting and accounting period controls.
- Billing owns invoice documents and lifecycle. AR owns receivable balances/allocations. AP owns payable balances/settlement obligations. Payment execution and settlement evidence have explicit ownership. Tax owns jurisdictional tax policy. Reporting owns report definitions, mappings and presentation of governed facts. Closing owns close orchestration and controls, while Accounting owns the ledger close state.
- Syirkah remains a specialized policy/domain pack over explicit accounting/finance contracts.
- Inventory owns stock, products, warehouses and movements. Finance consumes approved valuation facts; the legacy `finance/inventory/` source is a migration candidate, not Finance ownership.

Do not create `ky_finance_core` as a catch-all. Introduce a shared package only when at least two independently owned capabilities need the same stable contract, no existing package is its correct owner, and the dependency does not create a cycle or import unrelated policy.

## Dependency rules

1. Shared primitives never depend on capabilities.
2. Capabilities depend on shared primitives and their own domain abstractions, not on sibling private implementation.
3. Cross-capability collaboration uses versioned public contracts, immutable DTOs, host-injected ports, events or read models.
4. Avoid mutual dependencies. If two capabilities need each other, move the shared contract down to a neutral owner or mediate through host composition.
5. Adapters depend inward on capability ports; domain packages do not depend on database/provider SDKs.
6. UI, Riverpod, routing, localization resources, document rendering and platform APIs stay outside Flutter-independent domain contracts.
7. Products and verticals compose capabilities. Finance is optional; POS-only, Commerce-only and Project-only profiles must not acquire it transitively.
8. Reuse Alhambra's existing plugin API/runtime/host. Do not add a second module manager or package manifest system.

## Current source map and migration status

| Source path | Classification | Direction |
|---|---|---|
| `ky_money/` | Shared primitive package | Keep small; preserve exact arithmetic and serialization contract |
| `alhambra_accounting/` | Neutral Accounting core contracts | SDK-only package; exact-money posting and master-data contracts are database-independent |
| `wallet/` | New Flutter-independent wallet account snapshot and exact transaction contracts | Additive Finance capability over `ky_money`; Passenger migration remains pending |
| `ky_accounting/`, `accounting/` | Accounting capability + legacy UI/source | Canonical Alhambra Accounting ownership; neutral package migration is additive and consumer-driven |
| `alhambra_accounting_sqlite/` | Neutral optional SQLite adapter | Depends only on `alhambra_accounting` and `sqlite3`; exact posting and master-data persistence; embedded/single-host scope |
| `ky_accounting_sqlite/` | Legacy SQLite compatibility package | Retains the double-based `ky_accounting` adapter and forwards exact/master-data APIs for existing imports; new consumers use `alhambra_accounting_sqlite` |
| `ky_billing_domain/` | New Flutter-independent exact invoice totals contract over `ky_money` | Additive contract; no legacy DTO or persistence migration yet |
| `ky_billing/`, `billing/` | Billing candidate + substantial legacy source | Harvest selectively; package shell and host dependencies still need repair |
| `ky_currency/` | Legacy currency/FX UI/provider | Separate value/reference data from FX, networking and UI |
| `ky_financial_core/` | Mixed legacy Finance UI/providers | Decompose by actual capability ownership; not canonical Finance Foundation |
| `cash/` | Cash-management legacy source | Migration source only; harvest verified financial behavior into `alhambra_finance_cash` after consumer and persisted-data review |
| `alhambra_finance_cash/` | New Finance Cash domain package | Keep database-independent; application authorization and variance approval remain pending |
| `alhambra_finance_cash_sqlite/` | Optional SQLite adapter over `alhambra_data.Database` | Host owns lifecycle, encryption, backup and platform qualification |
| `ky_cashier/` | Legacy cashier prototype mixing POS, catalog, people, ticketing, receipt and reporting concerns | Do not merge wholesale; POS/Commerce concerns stay in their owners; harvest only verified financial cash-management behavior |
| `ewallet/` | Wallet/stored-value source | Establish wallet liability, funds-flow and reconciliation contracts |
| `financial_closing/` | Close/report legacy source | Split close orchestration, Accounting controls and Reporting ownership |
| `inventory/` | Domain leakage / migration source | Move stock ownership to Inventory/Supply Chain after consumer audit |
| `acc_core/`, `acc_gl/` | Starter/placeholder candidates | Do not treat as canonical packages or publish as capabilities |

This is a bounded source classification, not a complete import/export/route/provider/persistence graph. See [M1-N Finance family source and package map](../../Docs/capabilities/finance/M1N_FAMILY_SOURCE_PACKAGE_MAP.md) for the inspected package counts, manifests, public barrels and explicit unknowns.

## Folder and package conventions

Prefer one capability folder per independently owned domain, not one folder per screen or class. Within a capability, organize by stable responsibility such as:

```text
<capability>/
  README.md
  AGENTS.md                 # only when capability-specific rules are needed
  <package>/
    lib/
      <package>.dart        # deliberate public API
      src/
        domain/
        application/
        ports/
        adapters/           # only if adapter is intentionally in this package
        presentation/       # only for a UI package
    test/
```

This is a convention, not a requirement to force every layer or nested package into every capability. Split adapters, UI and domain packages when independent adoption, platform constraints, dependency direction or release lifecycle justify it. Do not create empty folders or placeholder packages to make the tree look layered.

## Documentation ownership and delegated work

- This README is the family index and stable ownership/dependency policy. Keep it concise; do not append milestone diaries or duplicate each capability's detailed design.
- `AGENTS.md` contains family-wide implementation constraints. Capability-specific rules belong in that capability's `AGENTS.md`.
- Capability READMEs describe only that capability's purpose, ownership, package entry points, dependencies, adoption and status.
- Durable contracts and detailed architecture belong in `Docs/capabilities/finance/` (or the relevant capability documentation).
- Milestone audit/implementation evidence belongs in its milestone document. Link to it; do not copy it into multiple READMEs.
- A delegated agent changing one capability should normally edit that capability's files and docs only. Changes to this family README or family AGENTS require a demonstrated cross-capability ownership/dependency impact and should be coordinated with the family owner.
- Do not rewrite the whole README to add a local feature. Make the smallest relevant section change and preserve other agents' sections. If a family-level change is necessary, update this source of truth and all affected links in one PR.

## Required engineering rules

- Use exact money; never use binary floating point for authoritative monetary arithmetic.
- Keep financial records immutable after posting; corrections use reversal/adjustment flows.
- Enforce trusted tenant/legal-entity scope, authorization, period rules and stable idempotency at the durable boundary.
- Do not report a posting as committed before a durable transaction receipt exists.
- Keep audit, idempotency and outbox atomic with posting where required by the contract.
- Hydration, corruption and unsupported schema failures must be observable and fail closed.
- Trace imports, exports, routes, providers, persisted payloads, backups and consumers before moving or deleting legacy code.
- Preserve compatibility facades and migration fixtures until consumer and data migration evidence supports retirement.

## Canonical documentation

- [Finance capability architecture](../../Docs/capabilities/finance/README.md)
- [Wallet capability guide](wallet/README.md)
- [Passenger / Finance Wallet extraction M3](../../Docs/architecture/MOBILITY_PASSENGER_EXTRACTION_M3.md)
- [Finance family boundary proposal and rationale](../../Docs/capabilities/finance/FINANCE_FAMILY_FOUNDATION_BOUNDARIES.md)
- [Finance family source and package map](../../Docs/capabilities/finance/M1N_FAMILY_SOURCE_PACKAGE_MAP.md)
- [Finance M0 inventory and consolidation plan](../../Docs/FINANCE_MODULE_CONSOLIDATION_M0.md)
- [Cashier and POS consolidation M0](../../Docs/capabilities/finance/CASHIER_POS_CONSOLIDATION_M0.md)
- [Cashier and POS source audit M1](../../Docs/capabilities/finance/CASHIER_POS_SOURCE_AUDIT_M1.md)
- [Finance Cash Foundation M2](../../Docs/capabilities/finance/CASH_FOUNDATION_M2.md)
- [Finance Cash M2B — SQLite persistence](../../Docs/capabilities/finance/CASH_FOUNDATION_M2B.md)
- [Finance Cash M2C — application orchestration](../../Docs/capabilities/finance/CASH_FOUNDATION_M2C.md)
- [Finance-specific instructions](AGENTS.md)
- [Repository module catalog](../README.md)


### Atomic and composite components

- Component ownership follows atomic → composite → domain-specific layering. See [M1-Y Finance checklist composite](../../Docs/capabilities/finance/M1Y_FINANCE_CHECKLIST_COMPOSITE.md).
- Finance checklist status mapping and metadata composition remain Finance-owned; `alhambra_ui` supplies the atomic `AHStatusPill` renderer.
### Shared UI migration

- M1-W: [Shared UI primitive migration](../../Docs/capabilities/finance/M1W_SHARED_UI_PRIMITIVE_MIGRATION.md)
- M1-X: [Status and empty-state validation](../../Docs/capabilities/finance/M1X_STATUS_AND_EMPTY_STATE_VALIDATION.md)


### M1-Z Financial report disclosure composite

- [M1-Z architecture and migration record](../../Docs/capabilities/finance/M1Z_FINANCIAL_REPORT_DISCLOSURE_COMPOSITE.md) documents the Finance-owned disclosure status composite and its workflow boundaries.


### M2-A Financial report presentation composition

- [M2-A report presentation composition](../../Docs/capabilities/finance/M2A_FINANCIAL_REPORT_PRESENTATION_COMPOSITION.md) records the optional report release summary composition and the separation of compliance, disclosure and release governance.
