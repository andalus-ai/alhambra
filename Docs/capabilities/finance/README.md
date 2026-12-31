# Finance capability

Finance is an optional capability family. It owns financial truth and accounting policy; products compose only the capabilities they need.

## Responsibility boundaries

- Commerce owns catalog, cart, checkout and order workflows. Finance owns accounting treatment.
- Commerce/POS owns terminal, cashier, checkout and operational cash-session workflows; Finance owns cash funds, accountable cash movements, settlement/reconciliation and accounting treatment. POS remains independently composable without Finance.
- Project owns operational budgets and cost attribution; Finance owns accounting treatment and ledger records.
- Inventory/Supply Chain owns stock items, warehouses, quantities and movements. Finance consumes approved valuation events.
- Payment-provider execution is a host/adapter concern. A payment attempt or callback is not itself a ledger posting.
- Syirkah is a specialized Finance policy/domain pack, not a separate generic ledger.

## Architecture and correctness

- Use the shared Flutter-independent `ky_money` primitive; never add binary floating point to authoritative monetary arithmetic.
- Never add or compare different currencies without explicit conversion and rate policy.
- Posted journals are immutable; corrections use reversal/adjustment entries.
- Posting validates trusted tenant/company scope, authorization, account state, open period, balanced lines and stable source idempotency.
- Durable posting, ledger, idempotency, audit and outbox state need one atomicity boundary.
- Delivery is at-least-once unless an end-to-end protocol proves otherwise; consumers deduplicate by stable event identity.
- UI validation or in-memory posting construction is not proof of durable posting or authorization.
- Reuse Alhambra's existing plugin API/runtime/host; do not create another module manager.
- Do not retire legacy paths before tracing imports, exports, routes, providers, generated code, persisted formats, backups and consumers.

## Source topology

| Area | Classification |
|---|---|
| `ky_money/` | Canonical exact-money primitive. |
| `alhambra_accounting/` | Canonical neutral SDK-only Accounting contracts: scope, exact posting, CoA domain/validation and financial-period definition/lifecycle. |
| `ky_accounting/` | Transitional Flutter application/source package; compatibility re-exports neutral core contracts. |
| `alhambra_accounting_sqlite/` | Neutral optional SQLite adapter for exact posting and master-data contracts. |
| `ky_accounting_sqlite/` | Legacy double-based SQLite adapter and compatibility facade for neutral adapter APIs. |
| `ky_billing_domain/` | Exact invoice totals and immutable invoice snapshots. |
| `alhambra_finance_cash/` | Product-neutral exact-money cash domain and persistence ports; no POS or database dependency. |
| `alhambra_finance_cash_sqlite/` | Optional SQLite adapter over the neutral Alhambra Data database contract. |
| `ky_billing_application/` | Flutter-independent read and transactional issue ports. |
| `ky_billing_sqlite/` | Optional SQLite schema, migrations and transactional issue adapter over host-injected database. |
| `ky_billing/`, `billing/` | Legacy Billing source pending consolidation. |
| `ky_financial_core/` | Mixed legacy Finance models/providers/presentation. |
| `ky_currency/` | Legacy currency/FX source. |
| `cash/`, `ewallet/` | Legacy Treasury and stored-value source. |
| `ky_cashier/` | Legacy cashier prototype; migration source only, not canonical Finance ownership. |
| `financial_closing/` | Legacy close/report source. |
| `inventory/` | Ownership migration source; Inventory/Supply Chain owns stock. |

## Billing lifecycle contracts

- [M21 invoice draft approval lifecycle](BILLING_INVOICE_DRAFT_APPROVAL_M21.md) — revision-bound submit/approve/reject/withdraw state machine, separate authorization ports and append-only decision evidence. Approval does not issue an invoice.

## Billing approval persistence

- [M22 SQLite draft approval persistence](BILLING_SQLITE_DRAFT_APPROVAL_M22.md) — schema v4, immutable transition history, idempotent event replay, transactional state changes and revision-reset semantics.\n- [M23 approval reads and pending workflows](BILLING_APPROVAL_READ_WORKFLOWS_M23.md) — separately authorized approval status/history reads and tenant/legal-entity-scoped, keyset-paginated pending inbox.
- [M24 approval authorization integration](BILLING_APPROVAL_AUTHORIZATION_INTEGRATION_M24.md) — host policy evaluation, persisted submitter context, separation-of-duties inputs and fail-closed immutable authorization evidence.

## Accounting SQLite adapter extraction

- [M1i neutral SQLite adapter extraction](ACCOUNTING_SQLITE_NEUTRAL_ADAPTER_M1I.md) — exact posting and master-data persistence moved to a neutral package; legacy double-based compatibility remains in `ky_accounting_sqlite`.

## Accounting master-data contracts

- [M3-K5 master-data contracts](../../../modules/finance/alhambra_accounting/Docs/MASTER_DATA_CONTRACTS.md) — neutral CoA and financial-period domain ownership.
- [M3-K6 master-data transaction](../../../modules/finance/alhambra_accounting/Docs/MASTER_DATA_TRANSACTION.md) — combined exact-posting/master-data transaction, optimistic concurrency, atomic audit and outbox requirements.

## Cashier and POS boundary

The generic POS capability remains Commerce-owned. Finance consumes versioned shift-close and tender-settlement evidence; it owns financial cash balances, cash movements, reconciliation results and Accounting integration. Do not merge the legacy `ky_cashier` application into Finance wholesale. See [Cashier and POS Consolidation M0](CASHIER_POS_CONSOLIDATION_M0.md) for source disposition and migration gates.

## Cash foundation

- [Finance Cash Foundation M2](CASH_FOUNDATION_M2.md) — domain ownership and exact-money contracts.
- [Finance Cash M2B](CASH_FOUNDATION_M2B.md) — optional SQLite schema, durable transaction adapter and persistence tests.

## Cashier and POS consolidation

- [Cashier and POS consolidation M0](CASHIER_POS_CONSOLIDATION_M0.md)
- [Cashier and POS source audit M1](CASHIER_POS_SOURCE_AUDIT_M1.md)

## Architecture and migration evidence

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
- [M1-P secondary report hydration boundary](M1P_SECONDARY_REPORT_HYDRATION.md)
- [M1-Q report export hydration boundary](M1Q_REPORT_EXPORT_HYDRATION.md)
- [M1-R authoritative consumer and export inventory](M1R_AUTHORITATIVE_CONSUMER_AND_EXPORT_INVENTORY.md)
- [M1-S General Ledger and Trial Balance exports](M1S_GL_AND_TRIAL_BALANCE_EXPORTS.md)
- [M1-T Accounting package boundary and dependency audit](M1T_KY_ACCOUNTING_PACKAGE_BOUNDARY.md)
- [M0 consolidation baseline](../../FINANCE_MODULE_CONSOLIDATION_M0.md)
- [M1 source and consumer audit](M1_SOURCE_AND_CONSUMER_AUDIT.md)
- [M1-N family source and package map](M1N_FAMILY_SOURCE_PACKAGE_MAP.md)
- [M1-O dependency and optionality audit](M1O_DEPENDENCY_OPTIONALITY_AUDIT.md)
- [M1-P dependency edge disposition and targeted repairs](M1P_EDGE_DISPOSITION_AND_TARGETED_REPAIRS.md)
- [M1-Q comment-aware Dart source scanner](M1Q_COMMENT_AWARE_SOURCE_SCANNER.md)
- [M1-V Accounting UI boundary inventory](M1V_ACCOUNTING_UI_BOUNDARY_INVENTORY.md)
- [M1-W shared UI primitive migration](M1W_SHARED_UI_PRIMITIVE_MIGRATION.md)
- [M3-A atomic posting ports](M3A_ATOMIC_POSTING_PORTS.md)
- [M3-B SQLite posting adapter](M3B_SQLITE_POSTING_ADAPTER.md)
- [M3-C exact Money journal contract](M3C_EXACT_MONEY_JOURNAL_CONTRACT.md)
- [M3-D exact ledger persistence boundary](M3D_EXACT_LEDGER_PERSISTENCE.md)
- [M3-E SQLite exact ledger persistence](M3E_SQLITE_EXACT_LEDGER.md)
- [M3-F exact posting application coordinator](M3F_EXACT_POSTING_COORDINATOR.md)
- [M3-G authoritative posting context](M3G_AUTHORITATIVE_POSTING_CONTEXT.md)
- [M3-H CoA and period persistence integration audit](M3H_COA_AND_PERIOD_PERSISTENCE_AUDIT.md)
- [M3-I strict financial-period snapshot import](M3I_STRICT_PERIOD_SNAPSHOT_IMPORT.md)
- [M3-J-A authoritative posting-context conformance](M3JA_AUTHORITATIVE_CONTEXT_CONFORMANCE.md)
- [M3-J-B exact SQLite transaction lifecycle](M3JB_EXACT_SQLITE_TRANSACTION_LIFECYCLE.md)
- [M3-K1 shared Accounting master-data transaction](M3K1_SHARED_ACCOUNTING_MASTER_DATA_TRANSACTION.md)
- [M3-K2 product-neutral Alhambra Accounting ownership](M3K2_PRODUCT_NEUTRAL_ACCOUNTING_OWNERSHIP.md)
- [M3-K3 neutral Accounting core contracts](M3K3_NEUTRAL_ACCOUNTING_CORE_CONTRACTS.md)
- [M3-K4 exact posting contract extraction](M3K4_EXACT_POSTING_CONTRACT_EXTRACTION.md)
- [Billing consolidation M0](BILLING_CAPABILITY_CONSOLIDATION_M0.md)
- [Billing source and consumer audit M1](BILLING_SOURCE_AND_CONSUMER_AUDIT_M1.md)
- [Billing host adapter contract M2-D2](BILLING_HOST_ADAPTER_CONTRACT_M2D2.md)
- [Billing application read contract M2-D3](BILLING_APPLICATION_READ_CONTRACT_M2D3.md)
- [Billing host reader source audit M2-D4](BILLING_HOST_READER_SOURCE_AUDIT_M2D4.md)
- [Billing persistence architecture M2-E1](BILLING_PERSISTENCE_ARCHITECTURE_M2E1.md)
- [Billing SQLite schema M2-E2](BILLING_SQLITE_SCHEMA_M2E2.md)
- [Billing immutable invoice snapshot M2-E3](BILLING_IMMUTABLE_SNAPSHOT_CONTRACT_M2E3.md)
- [Billing transactional issue contract M2-E4](BILLING_TRANSACTIONAL_ISSUE_CONTRACT_M2E4.md)
- [Billing SQLite issue coordinator M2-E5](BILLING_SQLITE_ISSUE_COORDINATOR_M2E5.md)
- [Billing billable source contract M18](BILLING_BILLABLE_SOURCE_CONTRACT_M18.md)
- [Billing invoice draft coordinator M19](BILLING_INVOICE_DRAFT_COORDINATOR_M19.md)
- [Billing invoice draft revision control M20](BILLING_INVOICE_DRAFT_REVISION_CONTROL_M20.md)

- [M1-U host-injected snapshot storage](M1U_HOST_INJECTED_SNAPSHOT_STORAGE.md)

## Readiness

Do not advertise nested packages as production-ready plugins or publish placeholders. Establish canonical package boundaries, deliberate public barrels, accurate manifests, durable posting ports, compatibility adapters and consumer/test evidence before source retirement or release.
