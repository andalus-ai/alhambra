# Finance M1d — ownership and migration disposition matrix

**Status:** Review baseline; family-level dispositions only.  
**Scope:** `modules/finance/**` and its capability boundaries.  
**Safety:** This document authorizes no source deletion, package rename, persisted-data migration or runtime behavior change.

## Purpose

Turn the M0/M1 source observations into explicit ownership decisions before implementation changes. The current Finance tree is a mixed legacy/application area, not one distributable package. A directory name, package manifest, exact-content hash or absent code-search result is not proof of domain ownership or safe retirement.

This matrix is deliberately family-level. It becomes a per-file plan only after the checkout-backed consumer and persistence evidence is attached.

## Disposition vocabulary

| Disposition | Meaning | Required evidence before execution |
|---|---|---|
| **Keep** | Retain in its current owner during consolidation | Unique behavior and current consumers understood |
| **Canonicalize** | Use as the starting point for a stable domain contract | Invariants, dependencies, API and tests reviewed; known correctness gaps tracked |
| **Migrate** | Move behavior to its rightful capability/package | Source and runtime consumers mapped; compatibility plan and owner acceptance |
| **Forward** | Preserve an old import/API as a compatibility facade | New canonical API exists; forwarding tests and deprecation window defined |
| **Freeze** | Stop adding new behavior while preserving compatibility | Owner, known consumers and replacement path recorded |
| **Retire** | Remove after migration | Zero remaining source/runtime/persistence/downstream consumers demonstrated; rollback and data retention addressed |

A disposition is a recommendation, not an execution approval. Unknown consumers block destructive action.

## Family-level disposition matrix

| Current family | Provisional owner | Disposition now | Intended target | Blocking evidence / implementation gate |
|---|---|---|---|---|
| `ky_accounting/accounting_core` | Accounting | **Canonicalize** | Flutter-independent Accounting domain/application contracts; exact money, immutable journal/posting DTOs and durable posting ports | Full consumer graph; decimal/minor-unit design; tenant/company/period authorization; idempotency, audit and outbox transaction boundary; public API and manifest tests |
| `ky_accounting` screens, providers and legacy adapters | Accounting presentation / host adapters | **Keep, then migrate selectively** | Optional Accounting UI contributions and host-injected query/command adapters | Route/provider registrations, app entry points, generated sources, imports and provider overrides |
| `accounting/` | Accounting | **Freeze overlap; keep unique read models** | One canonical GL/statement read-model and presentation surface | Compare semantics, query behavior, serialized fields and consumers against `ky_accounting`; do not infer equivalence from duplicate files |
| `ky_financial_core/` | Multiple Finance sub-capabilities | **Freeze; split by ownership** | AR, AP, Payment integration, Tax, Budgeting, Treasury/Banking and Asset integration as independently optional capabilities/adapters | Per-file responsibility and dependency map; downstream consumers; avoid creating a new all-encompassing Financial Core package |
| `ky_billing/` | Billing | **Keep workflow; canonicalize contracts separately** | Invoice/billing domain and application ports, with optional Flutter/Riverpod presentation | Separate invoice lifecycle from AR settlement; replace demo/in-memory repositories behind injected ports; exact amount + currency; tenant authorization and durable outbox evidence |
| `billing/` | Billing | **Freeze overlap; forward after canonical API exists** | Compatibility facade into canonical Billing contracts/presentation | Import, route, serialized model and host registration trace |
| `cash/` | Treasury / Cash Management | **Keep** | Cashbook, cash sessions, bank reconciliation and cash movement workflows | Trace consumers and persisted state; define cash-to-ledger posting contract; do not conflate cash balances with payment attempts or GL |
| `ewallet/` | Wallet / Stored Value | **Keep pending domain review** | Optional wallet capability with explicit stored-value liability, balance and transaction semantics | Determine whether it is stored value, a UI shell or provider integration; legal/accounting policy, persistence and consumer evidence |
| `financial_closing/` generic close/reporting | Accounting | **Migrate selectively** | Period-close orchestration and statements owned by Accounting | Close-state invariants, period locks, reports, persisted state and consumers mapped |
| `financial_closing/` Syirkah | Specialized Finance policy pack | **Keep separate** | Syirkah profit allocation and reporting policy over canonical ledger contracts | Preserve existing policy semantics; map reports, export formats, calculations and historical records |
| `inventory/` | Inventory / Supply Chain | **Migrate ownership; Finance consumes valuation facts** | Inventory-owned products, warehouses, stock movements and valuation facts; Finance valuation/accounting adapter | Inventory host and downstream consumers; stock schema and migration; valuation event identity, currency and accounting policy |
| `ky_currency/` | Finance foundation (or shared neutral money contract after cross-capability review) | **Freeze placeholder; design contract** | Currency metadata and exact monetary arithmetic with explicit rounding and conversion policy | Audit every consumer across Finance, Commerce, POS and Project; do not create competing Money types |
| `acc_core/`, `acc_gl/` | None established | **Freeze placeholders** | Deliberate packages only if a real independent capability and consumers are demonstrated | Package imports, path dependencies, release metadata and downstream consumers; Calculator scaffolds are not implementations |

## Canonical ownership rules

1. **Accounting owns financial truth.** Journal entries, ledger postings, account policy, period close and financial statements converge on one accounting model.
2. **Billing is not synonymous with AR.** Billing owns invoice lifecycle and charge calculation; AR owns receivable balances, aging, settlement and allocation. Billing issues receivable facts through explicit contracts.
3. **Payment execution is not posting.** Provider attempts, callbacks and payment UI are host/adapter concerns. A verified settlement fact may trigger an idempotent accounting command; it must not create a second ledger.
4. **Cash, bank and wallet are distinct.** Treasury owns cash/bank accounts and reconciliation. Wallet owns stored-value liabilities where applicable. Payment orchestration owns neither balance by default.
5. **Inventory owns stock operations.** Finance consumes approved, identified valuation facts and applies accounting policy; Finance does not own warehouse quantities or stock movements.
6. **Syirkah is policy, not a parallel ledger.** Specialized allocation rules integrate with canonical journal/posting contracts and preserve their own auditable calculations.
7. **Finance remains optional.** Project-only, Commerce-only and POS-only hosts must not gain a mandatory Finance dependency. Combined products connect through injected contracts and explicit host composition.

## Per-file evidence required before source movement

The next checkout-backed inventory must record one row per source/config/generated/migration artifact, with at least:

| Field | Required value |
|---|---|
| Path and blob SHA | Exact repository path and audited commit |
| Artifact kind | Domain, application, UI, adapter, test, generated, manifest, migration, fixture or documentation |
| Owning capability | One accountable owner; use `unknown` until reviewed |
| Imports/exports/parts | Incoming and outgoing edges, including source line |
| Runtime registration | Route, provider, plugin, app entry point and generated registration references |
| Persistence compatibility | JSON keys, database tables/columns, Hive/Isar/ObjectBox types, preferences, files, backup/export formats and migrations |
| External consumers | Other packages, applications and downstream repositories; record scan scope and limitations |
| Tests | Unit, integration, golden, migration, compatibility and host-composition coverage |
| Proposed disposition | Keep, Canonicalize, Migrate, Forward, Freeze or Retire |
| Migration/rollback | Compatibility facade, dual-read/write strategy if justified, backup/restore and rollback |
| Confidence and reviewer | Evidence-backed confidence, unresolved questions and responsible owner |

A scanner hit is a lead, not proof of execution. No-hit results are not proof of absence. Review comments, strings, dynamic registration, generated code, native storage and remote service contracts manually.

## Persistence and historical-data gate

Before changing any serialized model, database schema, key, enum value, identifier, rounding rule or ledger representation:

- Inventory existing production and test storage adapters, schemas, keys, adapters, generated serializers and schema versions.
- Capture representative legacy fixtures and verify round-trip behavior before and after migration.
- Define versioned readers and deterministic migration behavior; unknown enum/value handling must be explicit, not silently defaulted.
- Preserve source-document identity, tenant/company scope, currency, amount precision, timestamps, posting state, reversal links and audit provenance.
- Financial history is append-only: correct posted facts with reversal/adjustment entries, never rewrite or delete posted history to make a new model fit.
- Make migration idempotent and restart-safe; define backup, restore, reconciliation totals and rollback criteria.
- Prove concurrent migration and application-version compatibility where old and new app versions can coexist.
- Require an accountable owner to sign off before production data migration.

## Implementation sequence after M1 evidence

1. Complete persistence inventory and tests; include local, remote, native and exported/backup formats.
2. Complete per-file ownership/disposition matrix and resolve high-risk unknown consumers.
3. Establish Finance foundation contracts: exact money/currency, identifiers, tenant/company scope and versioned DTOs.
4. Establish Accounting public API and compatibility facades without deleting legacy paths.
5. Add durable posting ports with transactional idempotency, audit and outbox semantics.
6. Migrate one bounded consumer at a time; retain rollback and compatibility until adoption is demonstrated.
7. Retire a legacy family only after consumer, persistence, release and rollback gates pass.

## Current evidence limitations

- M0/M1 source reports describe selected source files and family-level observations, not a complete per-file checkout-backed audit.
- The merged source graph work covers literal Dart import/export/part relationships and lexical route/provider registration candidates. It is not a Dart AST or runtime call graph.
- The separate persistence-scanner proposal was not merged. Persistence coverage therefore remains an explicit audit gap; this document does not claim it is implemented.
- No source moves, deletes, package publication, data migration or runtime behavior changes are included in this milestone.

## Related documents

- [Finance capability architecture](README.md)
- [M1 source and consumer audit](M1_SOURCE_AND_CONSUMER_AUDIT.md)
- [M0 inventory and consolidation baseline](../../FINANCE_MODULE_CONSOLIDATION_M0.md)
- [Finance module family](../../../modules/finance/README.md)
