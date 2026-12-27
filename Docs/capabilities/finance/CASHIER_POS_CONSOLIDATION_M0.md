# Cashier and POS Consolidation M0

Status: **architecture baseline and source disposition only**. This milestone does not move, delete, rename, or rewrite runtime source and does not claim that legacy cashier code is production-ready.

## Decision

Consolidate the financial side of cashier operations under the optional Alhambra Finance family, while keeping the generic Point of Sale capability owned by Commerce/POS.

The word *cashier* currently describes two different concerns:

1. **POS operations**: registers, terminals, cashier workflow, cart/order checkout, till assignment, order lifecycle, receipt presentation and offline order submission.
2. **Financial control**: cash funds, cash movements, opening/closing balances, cash over/short, deposits, withdrawals, tender clearing, settlement evidence and reconciliation into Finance.

Do not combine these concerns into one package. Finance consumes POS financial evidence through versioned contracts and owns financial records and accounting treatment. POS remains usable without Finance; Finance must not depend on POS.

## Evidence inspected

| Source | Observed state | M0 disposition |
|---|---|---|
| `modules/finance/ky_cashier/` | Legacy Flutter application with product/category/employee/customer screens, ticketing, receipt HTML generation, reporting, local database helper and a starter package manifest. README is a template; manifest describes a new Flutter package. | Legacy migration source only. Not canonical Finance capability; do not publish or merge wholesale. |
| `modules/finance/cash/` | Legacy cash source with models, screens, states, utilities and widgets. | Candidate source for Treasury/Cash audit. |
| `modules/commerce/point_of_sales/` | Existing POS application organized into cashier, numpad, order, payment and promotion. README and AGENTS document staged extraction. | Canonical POS application owner during extraction. |
| `packages/alhambra_commerce_pos_domain/` | Pure-Dart POS order payload and outbox contracts; preserves `kaysir.pos.order.v1` and `kaysir.pos.order_outbox.v1` compatibility schemas. | Keep POS-owned; not a Finance package. |
| `modules/finance/AGENTS.md` and `modules/finance/README.md` | Explicitly define POS as owner of terminal/cash-session workflows and Finance as owner of financial truth. | Governing ownership rules. |

This is a bounded source inspection, not a complete dependency or persistence audit. Imports, exports, routes, provider registrations, generated code, database keys, serialized payloads, backups, downstream consumers and runtime host composition remain to be traced before source movement.

## Canonical ownership

| Concern | Owner | Finance interaction |
|---|---|---|
| Register, terminal and cashier workflow | Commerce/POS | Supplies terminal, operator and shift evidence |
| Cart, order, checkout and order lifecycle | Commerce/POS | Supplies stable sale/order references and financial facts |
| Tender choice and payment execution | Payment capability / host adapter | Supplies verified payment and settlement evidence |
| Product/catalog/customer workflows | Commerce and their respective identity/customer capabilities | Finance receives references only where needed |
| Cash drawer operations and accountable cash funds | Finance Treasury/Cash, with POS operational commands | Owns financial cash movements and balances |
| Cash opening float, counted cash and over/short determination | POS captures operational counts; Finance owns approved financial adjustments | Reconciles count evidence to cash ledger |
| Shift close and tender reconciliation | Finance reconciliation capability consumes POS shift close evidence | Owns reconciliation result and financial exceptions |
| Deposits, withdrawals, bank clearing and settlement | Finance Treasury/Payment | Owns clearing and financial records |
| Journal and ledger posting | Accounting | Posts only approved, scoped, idempotent financial events |
| Receipt layout, printing and device handling | POS / document and host adapters | Finance supplies governed financial data where required |
| Stock quantity and movement | Supply Chain/Inventory | Finance consumes approved valuation facts |
| F&B table, kitchen and service workflows | F&B domain (including `numou-fnb`) | Integrates through generic commerce/payment/finance contracts |

## Target capability topology

This is a logical ownership map, not an instruction to create all packages immediately.

```text
modules/
  commerce/
    point_of_sales/                 # POS application and cashier experience
      cashier/
      order/
      payment/                      # compatibility/application boundary only
      promotion/
      numpad/

  finance/
    cash/                           # Treasury/Cash capability (consolidate legacy source here)
    payments/                       # only if/when canonical Payment capability is established
    reconciliation/                 # financial reconciliation and exception workflow
    accounting/                     # journal, ledger and posting authority
    billing/                        # invoice lifecycle
    reporting/
```

Existing shared package boundaries remain canonical where already established. In particular, keep `alhambra_commerce_pos_domain` POS-owned. Do not introduce a Finance dependency into POS or a POS dependency into Finance.

## Required contracts

Cross-capability messages must be immutable, versioned, tenant/legal-entity scoped and idempotent. They should carry stable source identity and references, not duplicate another capability's aggregate.

At minimum, the POS-to-Finance integration must define:

- `PosShiftClosed`: tenant, legal entity, store, terminal, shift, cashier/operator references, opening float, tender totals, counted cash, variance, business date/timezone, source revision and stable event identity.
- `TenderSettlementEvidence`: tender type, provider/clearing reference, currency, gross/fee/net amounts, settlement status and source identity. A payment attempt or callback alone is not settlement.
- `CashMovementRecorded`: movement type, cash account/drawer reference, exact Money amount, currency, effective timestamp, operator, reason, approval and idempotency identity.
- `CashReconciliationResult`: expected vs counted amounts by currency/tender, variance classification, evidence references, reviewer/approval and resolution state.
- `FinancialPostingRequested`: source reference and governed accounting classification; Accounting's durable posting coordinator remains the only posting authority.

Use the existing canonical Finance Money/Currency contract. Never use `double` for authoritative monetary arithmetic. Do not infer currency, tenant or legal entity from UI defaults or untrusted payloads.

## Invariants

1. POS remains independently composable without Finance.
2. Finance owns financial truth; POS owns operational checkout and terminal workflow.
3. A POS sale/order is not itself a journal entry, and a payment callback is not proof of settlement.
4. Cash counts are evidence; approved cash movements and reconciliation adjustments are governed financial records.
5. Every authoritative financial write carries trusted tenant and legal-entity scope, authorization, stable idempotency and audit evidence.
6. Posted accounting records are immutable; correction uses reversal/adjustment.
7. Outbox delivery is at-least-once unless a stronger end-to-end protocol is proven. Consumers deduplicate by stable event identity.
8. Offline POS orders remain non-authoritative for Finance until verified/accepted through the defined integration contract.
9. No migration may discard legacy order, ticket, receipt, cash or settlement history.
10. No source retirement before compatibility, consumer and persistence evidence plus rollback plan is complete.

## Migration plan

### M0 — Ownership and inventory (this document)

- Establish the POS vs Finance boundary and classify legacy sources.
- Record known package and persistence contracts.
- Preserve all existing source paths and persisted schemas.

### M1 — Complete source and consumer graph

- Scan Dart imports/exports/part directives, package manifests, routes/deep links, Riverpod registrations and generated files.
- Trace all `ky_cashier` and `cash` models, APIs, database helpers, local keys, serialized fields, ticket IDs and receipt formats.
- Inspect POS cashier/order/payment consumers and all POS-to-Finance integrations.
- Identify duplicate models and classify them by semantic ownership, not names.
- Produce machine-readable source/consumer/persistence inventories; mark unknowns explicitly.

### M2 — Canonical Finance cash contracts

- Define exact-money cash account, drawer, movement, counted-balance, variance and reconciliation contracts.
- Define host-injected persistence and authorization ports.
- Define audit, idempotency, concurrency and atomic commit boundaries.
- Add serialization compatibility fixtures before adapting legacy data.

### M3 — POS/Finance integration

- Define versioned POS shift-close and tender-settlement evidence contracts.
- Implement adapters in the host/composition layer; keep both domain capabilities independent.
- Test duplicate delivery, replay, partial settlement, refunds, multi-tender sales, multiple currencies, offline recovery and closed-period handling.
- Accounting posting must use the existing durable posting coordinator.

### M4 — Selective source migration

- Harvest reusable cash-management behavior from `ky_cashier` and `cash` only after source graph and semantic review.
- Keep product/catalog/customer/employee/order/checkout concerns in their canonical capabilities.
- Preserve old imports through compatibility facades only where real consumers require them.
- Migrate persisted data only with versioned readers, verified backups, read-back, rollback and historical fixtures.

### M5 — Retirement and release readiness

- Remove legacy facades/source only after in-repository and downstream consumers are verified migrated.
- Replace starter manifests and placeholder tests with accurate package metadata and meaningful behavior tests.
- Require package smoke tests, formatter, analyzer, unit/integration tests and host composition tests.
- Do not publish or claim production readiness until durability, tenant isolation, authorization, audit, encryption/key management and backup/restore guarantees are demonstrated by concrete adapters.

## M0 acceptance

- [x] POS and Finance ownership are explicitly separated.
- [x] Existing source locations and known POS domain contracts are recorded.
- [x] No destructive source or persistence changes are made.
- [ ] Full dependency, consumer, route/provider and persistence inventory is complete.
- [ ] Canonical Finance Cash contracts and adapter tests exist.
- [ ] POS/Finance settlement and shift reconciliation integration is implemented and tested.

## Next gate

Proceed with M1 source/consumer/persistence graph. Do not move or delete `ky_cashier`, `cash` or POS application source until that audit is reviewed.
