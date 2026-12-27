# Cashier and POS Source Audit M1

Status: **partial static source and ownership audit**. This milestone records inspected source and confirmed risks. It does not claim a complete repository-wide or downstream consumer graph: GitHub source search did not return usable code-reference results, and no local checkout/import scanner or Flutter test run was available.

## 1. Executive disposition

The repository contains three different concerns that have historically been called cashier/cash/POS:

1. `modules/commerce/point_of_sales/`: current generic POS application source (cashier experience, terminal selection, cart/order, payment/tender UI, promotion, numpad and offline outbox integration).
2. `modules/finance/ky_cashier/`: legacy cashier prototype/application. It mixes catalog, employees, customers, tickets, receipt/report screens and a local SQLite ticket table. It is not a Finance domain package.
3. `modules/finance/cash/`: legacy cash-flow/transaction demo. It mixes dashboard UI, sample transactions, in-memory state and simple income/expense reports. It is not a Treasury ledger or durable cash-management capability.

**Decision:** retain POS ownership in Commerce/POS. Finance should own accountable cash balances/movements, treasury controls, settlement evidence, financial reconciliation and accounting treatment. Harvest legacy Finance source only after contracts and persistence migration are designed.

## 2. Inspected source inventory

### 2.1 Legacy Finance cashier

| Path | Observed behavior | Disposition |
|---|---|---|
| `ky_cashier/pubspec.yaml` | Starter package manifest; package name `ky_cashier`, generic description, version `0.0.1`; only Flutter and test/lints dependencies declared. | Not a complete or accurate production package manifest. |
| `ky_cashier/lib/ky_cashier.dart` | Generated Calculator scaffold. | No canonical business API. |
| `ky_cashier/lib/kays_pos.dart` | Empty library declaration. | No usable public POS API. |
| `ky_cashier/lib/pos_home.dart`, `menu.dart`, `billing.dart`, `ticketing.dart`, `ticketing_detail.dart` | Legacy POS/cashier screens and workflows. | POS/Commerce migration source only. Inspect individual routes and consumers before retirement. |
| `ky_cashier/lib/addProduct.dart`, `addCategory.dart`, `productDetails.dart`, `categoryDetails.dart` | Product/category maintenance. | Commerce catalog ownership, not Finance. |
| `ky_cashier/lib/addEmployee.dart`, `employeeDetails.dart`, `registration.dart`, `models/Employee.dart`, `models/employeeList.dart` | Employee/registration concerns. | Identity/Workforce/host ownership, not Finance. |
| `ky_cashier/lib/customerDetails.dart` | Customer detail UI. | Customer/CRM ownership, not Finance. |
| `ky_cashier/lib/models/ticket.dart`, `ticketJson.dart` | Ticket line model and API JSON mapping; price/rate/subtotal are doubles. | Legacy persisted/API compatibility only; not authoritative Money contract. |
| `ky_cashier/lib/utils/database_helper.dart` | sqflite singleton and ticket table persistence. | Preserve and audit database before any migration. |
| `ky_cashier/lib/reports.dart` | Legacy reporting screen. | Report semantics and source data must be verified; do not assume accounting reports. |
| `ky_cashier/test/ky_cashier_test.dart` | Only generated Calculator arithmetic smoke test. | No meaningful cashier, ticket, persistence or migration coverage. |

### 2.2 Legacy Finance cash application

| Path | Observed behavior | Disposition |
|---|---|---|
| `cash/main_cash.dart` | Standalone Flutter MaterialApp dashboard with cash flow, P&L and transaction screens. | Legacy presentation/composition only. |
| `cash/models/transaction.dart` | Transaction ID, description, amount as `double`, date, income/expense type and category. No currency, tenant, legal entity, account, source identity or posting state. | Cannot be migrated as canonical financial transaction. Map only after domain semantics are established. |
| `cash/states/transaction_provider.dart` | Seeds five sample transactions and stores them in a StateNotifier list; add/update/delete mutate process memory. | Demo-only; not durable, auditable cash management. |
| `cash/states/cash_provider.dart` | Aggregates totals, daily cash flow and P&L using `double` and dynamic maps. | Presentation calculations only; not an accounting/treasury authority. |
| `cash/screens/transaction_screen.dart`, `cash_flow_screen.dart`, `profit_loss_screen.dart`, `cash/widgets/add_trx_form.dart` | UI for demo transactions and reports. | Replace with capability-backed application/read models when real workflows are built. |

### 2.3 Commerce POS application

The current module contains 395 tree entries under the four inspected source roots (including directories and files; this is a tree inventory count, not a source-file count). It is substantially broader than the legacy cashier prototype.

| Area | Inspected files / behavior | Ownership |
|---|---|---|
| `cashier/` | `pos_screen.dart`, terminal and transaction models, terminal/cashier providers, cart/catalog filters, customer UI, product profiles, experience/runtime-pack and touch-layout registries. | POS application/presentation; shared Product/Customer/Identity contracts must remain externally owned. |
| `order/` | Order models, fulfillment snapshot, payload mapper, checkout/receipt UI, order-save outbox and sync orchestration. | POS order orchestration and POS-owned order submission snapshot. |
| `payment/` | Payment model, tender evaluation/suggestions, payment dialog and tender status UI. | POS interaction only; authoritative payment execution/settlement must be Payment/host owned. |
| `promotion/` | Promotion model/provider and selection UI. | POS consumes Commerce promotion policy; authoritative eligibility/calculation belongs to Commerce service. |
| `numpad/` | Numpad provider and widget. | POS presentation/input utility. |

The POS module README explicitly says it remains a legacy application module under staged extraction, not an independently installable package. Its cashier/order state still composes Product, Customer, Terminal, Payment, Promotion, Commerce API and legacy Kaysir services. Directory separation is not proof of independent domain/package boundaries.

### 2.4 Existing extracted POS domain package

`packages/alhambra_commerce_pos_domain/` is already a meaningful Flutter-independent boundary:

- `POSOrderPayloadEnvelope` with persisted schema `kaysir.pos.order.v1`.
- `POSOrderSaveOutbox`, entry/status/activity and codec.
- Outbox snapshot schema `kaysir.pos.order_outbox.v1`.
- Legacy forwarding exports retained under POS order utility paths.
- Explicit separation between domain state/codec and host-owned persistence, encryption/key resolution, scheduling and transport.
- Tests and a persisted JSON fixture exist in the package tree.

Do not relocate this package to Finance. POS order payload/outbox is POS-owned even where Finance later consumes accepted order/payment/shift evidence.

The inspected POS repository rules also state that production offline sales require a host-injected durable snapshot store and host-managed key resolver; missing configuration must fail closed. The legacy resolver is explicitly deprecated, and memory storage is test/transient only. Do not silently weaken these rules during cashier consolidation.

## 3. Confirmed correctness and migration risks

### 3.1 Money and financial semantics

- Legacy cash `Transaction.amount` is `double`; there is no currency field or rounding policy.
- Legacy cashier `Ticket.rate` and `subtotal` are `double` and are persisted as SQLite `REAL`.
- POS `cashier/models/transaction.dart` and `payment/models/payment.dart` use `double` for subtotal/tax/discount/total/payment amount.
- POS tendering helper performs money normalization and denomination calculations on `double`.
- POS order payload mapper serializes order/payment amounts from application models without a visible currency/scale envelope in the inspected mapper.

These values must not be copied into the canonical Finance ledger or cash balance. Define exact Money and currency semantics first. Preserve old values for compatibility and conversion review; do not silently round or assume a currency.

### 3.2 Legacy SQLite ticket persistence

Inspected schema constants in `ky_cashier/lib/utils/database_helper.dart`:

- Table: `ticket_table_2`.
- Columns: `id`, `productname`, `quantity`, `productid`, `rate`, `subtotal`, `date`.
- Declared database version: `1`.
- Filename construction: `directory.path + 'tickets2.db'`.
- Amount columns: SQLite `REAL`.

Additional implementation hazards in the inspected helper/model:

- Database filename concatenation does not visibly insert a path separator.
- `_createDb` is declared `async void`, which prevents normal awaiting/error propagation at the method boundary.
- `truncateTicketList` starts a raw delete query without awaiting it and returns `0` regardless of actual affected rows.
- `Ticket.id` force-unwraps a nullable backing field; `toMap()` calls that getter in its null check, so a new ticket without an ID can fail before insert.
- The helper's table schema and date representation need fixture-based compatibility tests before migration.

These are defects to handle in a replacement/adapter, not permission to discard the database. Before any data move, locate actual installations/backups and establish the real path variants, table contents, app versions and row counts.

### 3.3 Demo state versus durable financial records

- Legacy cash provider initializes sample data and keeps state in process memory.
- Its update/delete operations can rewrite or remove historical transactions with no audit/reversal model.
- It has no durable repository, tenant/legal entity boundary, authorization, idempotency, concurrency control, audit/outbox or period controls.
- Its P&L aggregation treats every income category as revenue and expenses as either COGS or operating expenses; this is not a governed chart-of-accounts mapping.
- A cash-flow total over these sample transactions is not a cash account balance or bank reconciliation.

Do not reuse these models as Finance domain records. At most reuse UI layout ideas after a new read contract exists.

### 3.4 POS and offline state

- POS order payload mapper captures order, terminal, customer, fulfillment, items, payments, promotions and totals.
- The payload envelope carries schema version, idempotency key, source and prepared timestamp.
- Outbox domain codec/state is extracted, but host persistence/encryption/transport are deliberately outside that package.
- A POS order queued offline is not proof of accepted revenue, settled tender or a posted journal.
- Shift close, payment settlement and refund/void events need separate authoritative evidence and reconciliation semantics; none should be inferred from the order-save outbox alone.

## 4. Ownership and target source disposition

| Existing source | Canonical destination | Migration action |
|---|---|---|
| `ky_cashier` terminal/cashier/checkout/ticket screens | `modules/commerce/point_of_sales` (then extracted POS packages) | Keep one POS implementation; migrate consumers and behavior, not directory wholesale. |
| `ky_cashier` product/category maintenance | Commerce catalog | Retire duplicate UI only after consumer and data audit. |
| `ky_cashier` employee/registration | Identity/Workforce/host | Remove from POS/Finance domain; preserve external identity references. |
| `ky_cashier` customer screens | Customer/CRM capability | POS uses references and approved read contracts. |
| `ky_cashier` ticket model/SQLite table | POS order/history compatibility adapter | Preserve legacy schema; map to versioned POS order migration only after data fixtures and reconciliation. |
| `ky_cashier` reports | Reporting/Accounting/POS operations as semantics dictate | Classify each report by source and business meaning before moving. |
| `cash` transaction UI/demo provider | None as-is | Replace with capability-backed Treasury/Cash application contracts; retain only useful presentation patterns. |
| `cash` cash-flow/P&L calculations | Finance reporting over governed records | Do not reuse calculations as authoritative accounting reports. |
| POS payment/tender UI | Commerce/POS presentation | Integrate with Payment capability via host adapter; no Finance-owned duplicate checkout UI. |
| POS order outbox/domain | Existing `alhambra_commerce_pos_domain` | Keep POS-owned and preserve schemas/compatibility exports. |
| POS terminal/register/session workflow | POS | POS owns operational session lifecycle; Finance consumes authorized close evidence. |
| Cash movements, cash account balances, cash reconciliation and settlement | Finance Treasury/Cash + Payment/Finance integration | New contracts and durable application/adapter work; not present as a reliable capability in inspected legacy cash source. |

## 5. Required M2 contracts

Do not create an all-in-one cashier package. Define small contracts with explicit owners:

1. **Cash account/drawer** (Finance Treasury): legal-entity scope, account identity, currency, lifecycle and concurrency version.
2. **Cash movement** (Finance Treasury): immutable receipt/disbursement/transfer/adjustment, exact Money, effective time, source, reason, operator/approver, idempotency and audit reference.
3. **POS shift-close evidence** (POS produces, Finance consumes): stable shift/terminal/store/operator identity, business date/timezone, opening float, counted cash by currency, tender totals, variance and source revision.
4. **Tender settlement evidence** (Payment/host produces, Finance consumes): provider/clearing reference, tender type, currency, gross/fee/net, status, settlement timestamp and stable event identity.
5. **Reconciliation case/result** (Finance): expected versus counted/settled balances, evidence references, variance classification, review/approval and resolution lifecycle.
6. **Accounting posting request** (Finance Accounting): source reference and governed classification; existing durable posting coordinator remains sole posting authority.

Contracts must carry trusted tenant and legal-entity scope, use exact Money, be immutable/versioned, validate authorization at the durable boundary and support idempotent replay. Avoid a circular dependency: POS publishes evidence; Finance consumes it through host composition or public event contracts.

## 6. Consumer and persistence graph status

| Audit dimension | Status | Evidence / limitation |
|---|---|---|
| Source tree paths | Inspected | Recursive Git tree for four target roots. |
| Key source contents | Inspected | Finance AGENTS, legacy cash model/providers/screens, legacy cashier manifest/ticket/database helper/test, POS AGENTS/README/key models/providers/mappers/repository, POS domain README/manifest/exports/contracts. |
| Direct imports/exports across repository | **Incomplete** | No complete local clone or compiler/import graph available in this pass; GitHub code search returned no usable references. |
| Routes/deep links and Riverpod registration | **Incomplete** | Must trace root app composition and all route/provider registration files. |
| Generated sources/part directives | **Incomplete** | Must scan all Dart sources, generated outputs and `part`/export relationships. |
| Legacy SQLite real-world data/backups | **Unknown** | Repository helper shows schema intent only; no installed device databases or backups inspected. |
| Downstream application/package consumers | **Unknown** | Public repo source does not establish private or downstream app dependencies. |
| POS outbox persisted fixtures | Partially inspected | Domain package includes schema docs and fixture; storage/key/transport adapter must be inspected separately. |
| Automated validation | Not run | No local checkout/Flutter/Dart execution was available in this audit. |

Do not interpret missing search results as proof of no consumers.

## 7. M1 acceptance and next work

- [x] Identify and classify the three source areas.
- [x] Inspect legacy cashier package manifest, ticket model, ticket JSON mapper, SQLite helper and test.
- [x] Inspect legacy cash model/providers and representative UI composition.
- [x] Inspect POS module rules, source topology, order/payment models, tender helper, payload mapper and outbox repository boundary.
- [x] Confirm existing POS domain package and persisted schema names.
- [x] Record exact-money, durability, ownership and persistence hazards.
- [ ] Complete repository-wide Dart import/export/part/provider/route scan.
- [ ] Inspect root host composition and all POS/cashier launch registrations.
- [ ] Inspect POS storage package and concrete production host adapters, including database transaction/atomicity and key resolution.
- [ ] Establish actual legacy ticket database path(s), backup availability and real data fixtures.
- [ ] Identify downstream consumers and owners before compatibility facade retirement.

### Next gate

M1 is a **partial audit**, not authorization to move or delete code. Next, complete the consumer/route/provider and persistence scan. In parallel, M2 can define the Finance Treasury/Cash contracts independently, but must not import POS implementation types or assume a particular POS host/storage engine.
