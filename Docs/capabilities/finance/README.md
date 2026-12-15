# Finance capability

**Owner:** financial truth and accounting policy. Finance is optional; it is not a required dependency of Alhambra foundation, Project, Commerce or POS.

## Responsibility boundaries

Finance owns monetary contracts, accounting policy, journals and ledger postings, receivables/payables, billing/settlement contracts, cash and bank balances, wallets/stored value, tax, budgets, closing and financial reporting.

- Commerce owns catalog, cart, checkout and order workflows. Finance owns accounting treatment.
- POS owns terminal and cash-session workflows, not a second ledger.
- Project owns operational budgets and cost attribution; Finance owns accounting treatment and ledger records.
- Inventory/Supply Chain owns stock items, warehouses, quantities and movements. Finance consumes approved valuation events.
- Payment-provider execution is a host/adapter concern. A payment attempt or callback is not itself a ledger posting.
- Syirkah is a specialized Finance policy/domain pack, not a separate generic ledger.

## Current source topology

The Finance tree is a mixed source family containing candidate packages, legacy presentation areas and optional adapters. It is not one distributable Finance plugin.

| Area | Current classification |
|---|---|
| `ky_money/` | Canonical, Flutter-independent exact-money primitive. |
| `ky_billing_domain/` | New Flutter-independent exact invoice totals contract over `ky_money`; additive, not yet wired to legacy Billing. |
| `ky_accounting/`, `accounting/` | Accounting consolidation candidate plus legacy GL/statement presentation. |
| `ky_accounting_sqlite/` | Optional SQLite adapter; not a domain dependency. |
| `ky_billing/`, `billing/` | Large Billing source candidate plus legacy source; package shell/API still needs repair. |
| `ky_financial_core/` | Mixed legacy Finance models/providers/presentation; not a shared foundation. |
| `ky_currency/` | Legacy currency/FX source; separate reference data, FX and UI/network concerns. |
| `cash/` | Legacy cash-management source; audit under Treasury/Cash ownership. |
| `ewallet/` | Minimal stored-value source; establish Wallet liability lifecycle. |
| `financial_closing/` | Legacy close/report source; separate Accounting controls and Reporting. |
| `inventory/` | Ownership migration source; Inventory/Supply Chain owns stock and movements. |
| `acc_core/`, `acc_gl/` | Generated Calculator placeholders, not Accounting capabilities. |

See [M1-N Finance family source and package map](M1N_FAMILY_SOURCE_PACKAGE_MAP.md) for package counts, manifest/barrel findings, ownership mapping, limitations and migration gates. See [M1-O dependency and optionality audit](M1O_DEPENDENCY_OPTIONALITY_AUDIT.md) for the reproducible source-graph policy layer and CI artifacts.

## Architecture and correctness

- Finance is an optional capability family. Products compose only the capabilities they need.
- Never use binary floating point for authoritative monetary arithmetic. Use exact decimal or integer minor units with explicit currency and rounding policy.
- Never add/compare different currencies without an explicit conversion and rate policy.
- Posted journals are immutable; corrections use reversal/adjustment entries.
- Posting validates trusted company/tenant scope, authorization, account state, open period, balanced lines and stable source idempotency.
- Durable posting, ledger lines, idempotency, audit and outbox state need a documented atomicity boundary.
- Delivery is at-least-once unless an end-to-end protocol proves otherwise; consumers deduplicate by stable event identity.
- UI validation or in-memory posting construction is not proof of durable posting or authorization.
- Shared primitives remain Flutter-independent. Capability collaboration uses public contracts, immutable DTOs, host-injected ports, events or read models. Avoid private sibling imports and cycles.
- Reuse Alhambra's existing plugin API/runtime/host; do not create another module manager.
- Do not mass-move or delete legacy paths before tracing imports, exports, routes, providers, generated code, persisted formats, backups and consumers.

## Capability architecture and migration evidence

- [Finance family and shared foundation boundaries](FINANCE_FAMILY_FOUNDATION_BOUNDARIES.md)
- [Finance M0 inventory and consolidation baseline](../../FINANCE_MODULE_CONSOLIDATION_M0.md)
- [Finance M1 source and consumer audit](M1_SOURCE_AND_CONSUMER_AUDIT.md)
- [M1-D ownership and migration disposition](M1D_OWNERSHIP_AND_MIGRATION_DISPOSITION.md)
- [M1-E persistence and serialization evidence](M1E_PERSISTENCE_AND_SERIALIZATION_EVIDENCE.md)
- [M1-F persistence inventory](M1F_PERSISTENCE_INVENTORY.md) and [machine-readable inventory](M1F_PERSISTENCE_INVENTORY.json)
- [M1-G local snapshot and runtime wiring](M1G_LOCAL_SNAPSHOT_AND_RUNTIME_WIRING.md)
- [M1-H storage boundary and migration architecture](M1H_STORAGE_BOUNDARY_AND_MIGRATION_ARCHITECTURE.md)
- [M1-J append-only posted-ledger guard](M1J_POSTED_LEDGER_APPEND_ONLY_GUARD.md)
- [M1-K fail-closed ledger hydration](M1K_FAIL_CLOSED_LEDGER_HYDRATION.md)
- [M1-L ledger consumer hydration boundary](M1L_LEDGER_CONSUMER_HYDRATION.md)
- [M1-M financial statement and period-close hydration boundary](M1M_REPORT_AND_PERIOD_CLOSE_HYDRATION.md)
- [M1-O dependency and optionality audit](M1O_DEPENDENCY_OPTIONALITY_AUDIT.md)
- [M1-P dependency edge disposition and targeted repairs](M1P_EDGE_DISPOSITION_AND_TARGETED_REPAIRS.md)
- [M3-A atomic posting ports](M3A_ATOMIC_POSTING_PORTS.md)
- [M3-B SQLite posting adapter](M3B_SQLITE_POSTING_ADAPTER.md)
- [M3-C exact Money journal contract](M3C_EXACT_MONEY_JOURNAL_CONTRACT.md)
- [Billing capability consolidation M0](BILLING_CAPABILITY_CONSOLIDATION_M0.md)
- [Billing source and consumer audit M1](BILLING_SOURCE_AND_CONSUMER_AUDIT_M1.md)

## Readiness

Do not advertise current nested packages as production-ready plugins or publish placeholder packages. Establish canonical package boundaries, deliberate public barrels, accurate manifests, durable posting ports, compatibility adapters and consumer/test evidence before source retirement or release.

See [Finance module family](../../../modules/finance/README.md), [module catalog](../../../modules/README.md) and [documentation structure](../../DOCUMENTATION_STRUCTURE.md).

See [M1-L ledger consumer hydration boundary](M1L_LEDGER_CONSUMER_HYDRATION.md) for the first UI migration of General Ledger, Trial Balance and Journal Approval to the observable hydration lifecycle.
