# Finance capability

**Owner:** financial truth and accounting policy. Finance is optional; it is not a required dependency of Alhambra foundation, Project, Commerce or POS.

## Responsibility boundaries

Finance owns monetary contracts, accounting policy, journals and ledger postings, receivables/payables, billing/settlement contracts, cash and bank balances, wallets/stored value, tax, budgets, closing and financial reporting.

- Commerce owns catalog, cart, checkout and order workflows. Finance owns accounting treatment.
- POS owns terminal and cash-session workflows, not a second ledger.
- Project owns operational budgets and cost attribution; Finance owns accounting treatment and ledger records.
- Inventory/Supply Chain owns stock items, warehouses, quantities and movements. Finance consumes approved valuation events.
- Payment-provider execution is a host/adapter concern. A payment attempt or callback is not itself a ledger posting.
- Syirkah is a specialized finance policy/domain pack, not a separate generic ledger.

## Current source topology

The current modules/finance tree is a mixed legacy/application area with nested package candidates. It is not yet a single distributable Finance plugin.

| Area | Current role / caveat |
|---|---|
| ky_accounting/ | Strongest accounting consolidation candidate; newer accounting-core models/services plus legacy screens. Public barrel is empty and manifest/dependency audit remains open. |
| ky_financial_core/ | Broad legacy Finance UI/providers (AP, AR, journal, payment, tax, budget, bank, assets, trial balance); not a clean domain core. |
| accounting/ | Legacy GL, ledger and statement UI/read models overlapping ky_accounting. |
| billing/, ky_billing/ | Legacy billing UI/source plus a placeholder nested package; canonical billing boundary needs consumer audit. |
| cash/ | Cashbook and cash-flow UI/providers; separate from the accounting ledger. |
| ewallet/ | Minimal legacy area; distinguish stored-value liability from payment execution and cashbook. |
| financial_closing/ | Closing/report UI and Syirkah report app; period close belongs to Accounting. |
| inventory/ | Legacy stock/product/warehouse UI currently under Finance; stock ownership belongs to Inventory/Supply Chain. |
| ky_currency/ | Legacy currency converter UI/provider package; not the canonical value contract. |
| ky_money/ | New Flutter-independent exact coefficient/scale Money contract; no consumer migrations yet. |
| acc_core/, acc_gl/ | Generated Calculator starter packages, not Finance Core or General Ledger implementations. |

See [M3-A atomic posting ports](M3A_ATOMIC_POSTING_PORTS.md) for the transaction and idempotency contract, and [M3-B SQLite posting adapter](M3B_SQLITE_POSTING_ADAPTER.md) for the optional embedded adapter and its production gates. See [Finance M0 inventory and consolidation baseline](../../FINANCE_MODULE_CONSOLIDATION_M0.md) for the initial inventory and staged migration gates. See [M1 source and consumer audit](M1_SOURCE_AND_CONSUMER_AUDIT.md) for verified source evidence, current risks and the remaining consumer-graph gaps. See [M1d ownership and migration disposition](M1D_OWNERSHIP_AND_MIGRATION_DISPOSITION.md) for family-level ownership decisions and migration gates. See [M1e persistence and serialization evidence](M1E_PERSISTENCE_AND_SERIALIZATION_EVIDENCE.md) for scanner coverage, CI evidence and the remaining manual compatibility inventory. See [M1f persistence inventory](M1F_PERSISTENCE_INVENTORY.md) and its [machine-readable companion](M1F_PERSISTENCE_INVENTORY.json) for the bounded source-reviewed inventory and explicit unknowns. See [M1g local snapshot and runtime wiring](M1G_LOCAL_SNAPSHOT_AND_RUNTIME_WIRING.md) for the source-confirmed default preference adapters, fixed keys, failure behavior and posted-ledger clearing hazard.
See [Finance M0 inventory and consolidation baseline](../../FINANCE_MODULE_CONSOLIDATION_M0.md) for the initial inventory and staged migration gates. See [M1 source and consumer audit](M1_SOURCE_AND_CONSUMER_AUDIT.md) for verified source evidence, current risks and the remaining consumer-graph gaps. See [M1d ownership and migration disposition](M1D_OWNERSHIP_AND_MIGRATION_DISPOSITION.md) for family-level ownership decisions and migration gates. See [M1e persistence and serialization evidence](M1E_PERSISTENCE_AND_SERIALIZATION_EVIDENCE.md) for scanner coverage, CI evidence and the remaining manual compatibility inventory. See [M1f persistence inventory](M1F_PERSISTENCE_INVENTORY.md) and its [machine-readable companion](M1F_PERSISTENCE_INVENTORY.json) for the bounded source-reviewed inventory and explicit unknowns. See [M1g local snapshot and runtime wiring](M1G_LOCAL_SNAPSHOT_AND_RUNTIME_WIRING.md) for the source-confirmed default preference adapters, fixed keys, failure behavior and posted-ledger clearing hazard. See [M1-J append-only posted-ledger guard](M1J_POSTED_LEDGER_APPEND_ONLY_GUARD.md) for the defensive block against clearing persisted posted history. See [M1-K fail-closed ledger hydration](M1K_FAIL_CLOSED_LEDGER_HYDRATION.md) for strict schema validation, corruption handling and observable hydration status.
See [M3-A atomic posting ports](M3A_ATOMIC_POSTING_PORTS.md) for the transaction, source-idempotency, audit and outbox persistence contract; this is a port contract, not a production database adapter. See [Finance M0 inventory and consolidation baseline](../../FINANCE_MODULE_CONSOLIDATION_M0.md) for the initial inventory and staged migration gates. See [M1 source and consumer audit](M1_SOURCE_AND_CONSUMER_AUDIT.md) for verified source evidence, current risks and the remaining consumer-graph gaps. See [M1d ownership and migration disposition](M1D_OWNERSHIP_AND_MIGRATION_DISPOSITION.md) for family-level ownership decisions and migration gates. See [M1e persistence and serialization evidence](M1E_PERSISTENCE_AND_SERIALIZATION_EVIDENCE.md) for scanner coverage, CI evidence and the remaining manual compatibility inventory. See [M1f persistence inventory](M1F_PERSISTENCE_INVENTORY.md) and its [machine-readable companion](M1F_PERSISTENCE_INVENTORY.json) for the bounded source-reviewed inventory and explicit unknowns. See [M1g local snapshot and runtime wiring](M1G_LOCAL_SNAPSHOT_AND_RUNTIME_WIRING.md) for the source-confirmed default preference adapters, fixed keys, failure behavior and posted-ledger clearing hazard.
See [Finance M0 inventory and consolidation baseline](../../FINANCE_MODULE_CONSOLIDATION_M0.md) for the initial inventory and staged migration gates. See [M1 source and consumer audit](M1_SOURCE_AND_CONSUMER_AUDIT.md) for verified source evidence, current risks and the remaining consumer-graph gaps. See [M1d ownership and migration disposition](M1D_OWNERSHIP_AND_MIGRATION_DISPOSITION.md) for family-level ownership decisions and migration gates. See [M1e persistence and serialization evidence](M1E_PERSISTENCE_AND_SERIALIZATION_EVIDENCE.md) for scanner coverage, CI evidence and the remaining manual compatibility inventory. See [M1f persistence inventory](M1F_PERSISTENCE_INVENTORY.md) and its [machine-readable companion](M1F_PERSISTENCE_INVENTORY.json) for the bounded source-reviewed inventory and explicit unknowns. See [M1g local snapshot and runtime wiring](M1G_LOCAL_SNAPSHOT_AND_RUNTIME_WIRING.md) for the source-confirmed default preference adapters, fixed keys, failure behavior and posted-ledger clearing hazard. See [M1h storage boundary and migration architecture](M1H_STORAGE_BOUNDARY_AND_MIGRATION_ARCHITECTURE.md) for the missing legacy dependency, existing Alhambra storage contracts and safe Finance persistence target.
See [Finance Money and Currency contract](../../FINANCE_MONEY_CONTRACT_M2A.md) for the exact value model and M2-B implementation boundary. See [Finance M0 inventory and consolidation baseline](../../FINANCE_MODULE_CONSOLIDATION_M0.md) for the initial inventory and staged migration gates. See [M1 source and consumer audit](M1_SOURCE_AND_CONSUMER_AUDIT.md) for verified source evidence, current risks and the remaining consumer-graph gaps. See [M1d ownership and migration disposition](M1D_OWNERSHIP_AND_MIGRATION_DISPOSITION.md) for family-level ownership decisions and migration gates. See [M1e persistence and serialization evidence](M1E_PERSISTENCE_AND_SERIALIZATION_EVIDENCE.md) for scanner coverage, CI evidence and the remaining manual compatibility inventory. See [M1f persistence inventory](M1F_PERSISTENCE_INVENTORY.md) and its [machine-readable companion](M1F_PERSISTENCE_INVENTORY.json) for the bounded source-reviewed inventory and explicit unknowns. See [M1g local snapshot and runtime wiring](M1G_LOCAL_SNAPSHOT_AND_RUNTIME_WIRING.md) for the source-confirmed default preference adapters, fixed keys, failure behavior and posted-ledger clearing hazard.
See [Billing capability consolidation M0](BILLING_CAPABILITY_CONSOLIDATION_M0.md) for Billing ownership, invariants, composition profiles and staged migration gates. See [Finance M0 inventory and consolidation baseline](../../FINANCE_MODULE_CONSOLIDATION_M0.md) for the initial inventory and staged migration gates. See [M1 source and consumer audit](M1_SOURCE_AND_CONSUMER_AUDIT.md) for verified source evidence, current risks and the remaining consumer-graph gaps. See [M1d ownership and migration disposition](M1D_OWNERSHIP_AND_MIGRATION_DISPOSITION.md) for family-level ownership decisions and migration gates. See [M1e persistence and serialization evidence](M1E_PERSISTENCE_AND_SERIALIZATION_EVIDENCE.md) for scanner coverage, CI evidence and the remaining manual compatibility inventory. See [M1f persistence inventory](M1F_PERSISTENCE_INVENTORY.md) and its [machine-readable companion](M1F_PERSISTENCE_INVENTORY.json) for the bounded source-reviewed inventory and explicit unknowns.

## Non-negotiable correctness rules

- Never use binary floating point for authoritative monetary arithmetic. Use exact decimal or integer minor units with explicit currency and rounding policy.
- Never add/compare different currencies without an explicit conversion and rate policy.
- Posted journals are immutable; corrections use reversal/adjustment entries.
- Posting validates trusted company/tenant scope, authorization, account state, open period, balanced lines and stable source idempotency.
- Durable posting, ledger lines, idempotency, audit and outbox state need a documented atomicity boundary.
- Delivery is at-least-once unless an end-to-end protocol proves otherwise; consumers deduplicate by stable event identity.
- UI validation or in-memory posting construction is not proof of durable posting or authorization.

## Composition

A Finance-only product may compose accounting and selected sub-capabilities. POS/Commerce integrate through source-document and posting contracts. Project-only must not acquire Finance transitively. Do not make every Finance sub-capability mandatory merely because it shares a directory.

## Readiness

Do not advertise current nested packages as production-ready plugins or publish placeholder packages. Establish canonical package boundaries, public barrels, accurate manifests, durable posting ports, compatibility adapters and consumer/test evidence before source retirement or release.

See [Finance module family](../../../modules/finance/README.md), [module catalog](../../../modules/README.md) and [documentation structure](../../DOCUMENTATION_STRUCTURE.md).

See [Finance family and shared foundation boundaries](FINANCE_FAMILY_FOUNDATION_BOUNDARIES.md) for the family-versus-capability distinction, the narrow `ky_money` foundation policy, dependency direction and delegated documentation ownership.
