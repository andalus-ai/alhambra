# Legacy Finance Cash Source and Consumer Audit — M1b

Status: **bounded source audit complete for `modules/finance/cash/`; dynamic/external consumers and deployed data remain unverified.**

This is the second source audit under [Cashier and POS Consolidation M0](CASHIER_POS_CONSOLIDATION_M0.md), following [M1a — legacy cashier source, consumer and persistence audit](CASHIER_POS_SOURCE_CONSUMER_PERSISTENCE_AUDIT_M1A.md). It examines the separate legacy `cash/` tree against the already-existing Finance Cash domain, application and SQLite packages. It does not move, delete, rename, or rewrite runtime source.

## Evidence and scope

Evidence inspected on the main branch at tree `8b473653d9108ba19e241d3baca1d532da5ad26b`:

- All tracked files under `modules/finance/cash/`.
- All nine Dart source files, including model, screens, state providers, form and date utility.
- Existing Finance Cash domain/application/SQLite package READMEs, public barrels, domain tests and application authorization test.
- Repository code searches for `modules/finance/cash`, `CashFlowScreen` and `transactionProvider`; no in-repository matches were returned outside the source itself.

The search and source graph are lexical evidence, not proof of runtime reachability. Dynamic loading, reflection, external apps, forks, deployed copies and local data outside the repository remain unknown.

## Inventory

| Area | Source | Observed behavior |
|---|---|---|
| Standalone host | `main_cash.dart` | Defines its own `main()`, `ProviderScope`, `MaterialApp` and dashboard. No plugin registration or host-injected dependency is visible. |
| Transaction model | `models/transaction.dart` | One mutable-style value object with ID, description, `double amount`, date, income/expense type and broad category enum. No account, currency, tenant, legal entity, source reference, actor, approval or idempotency identity. |
| Transaction state | `states/transaction_provider.dart` | `StateNotifierProvider` initializes five hard-coded sample transactions using `DateTime.now()`. Add/update/delete mutate only in-memory Riverpod state. |
| Report state | `states/cash_provider.dart` | Filters the in-memory list and calculates cash-flow and profit/loss maps using `double`. The file has duplicate imports and returns untyped `Map<String, dynamic>` report contracts. |
| Cash-flow presentation | `screens/cash_flow_screen.dart` | Displays totals and category breakdowns for the selected date range. Uses a fixed dollar currency symbol. |
| Profit/loss presentation | `screens/profit_loss_screen.dart` | Computes revenue, COGS, gross profit, operating expenses and net profit from the same simple transaction list. Uses a fixed dollar currency symbol. |
| Transaction presentation | `screens/transaction_screen.dart` | Lists, edits and deletes local sample transactions. Filter/sort menu options are mostly placeholders; only newest-first ordering is actually applied. |
| Entry form | `widgets/add_trx_form.dart` | Parses user input with `double.tryParse`, accepts a positive amount and writes to the in-memory notifier. The UI displays a dollar prefix. |
| Date helper | `utils/date_formatter.dart` | Relative local date labels; not a fiscal/business calendar contract. |
| Tests and manifest | None in this tree | No package manifest, test directory or package README is present under this legacy source folder. |

## Semantic classification

The folder name `cash` overstates what this source implements. It is a small transaction-entry and report demonstration, not an accountable cash/funds ledger.

### What the source does represent

- A generic income/expense transaction list.
- A small category taxonomy for sales, services, investments, COGS, wages and operating-expense examples.
- In-memory add, update and delete interactions.
- Simple date-filtered totals and category summaries.
- A basic dashboard with cash-flow and profit/loss screens.

### What it does not represent

- Cash accounts, drawers, petty-cash funds or bank/cash account balances.
- Immutable cash movements, receipts, disbursements, transfers or adjustments.
- Opening-balance funding or account lifecycle/revision rules.
- Physical cash counts, expected-vs-counted variance or approval.
- Tenant/legal-entity isolation, authenticated actor context or authorization.
- Durable persistence, audit history, idempotency, transactional outbox or concurrency controls.
- Settlement evidence, POS shift close, bank clearing or reconciliation.
- Accounting journal, ledger, fiscal-period or governed financial-report contracts.

A generic `TransactionType.income/expense` is not equivalent to a `CashMovement`. The legacy transaction object has no cash account or source identity, and the report starts cumulative cash flow from zero rather than reading an accountable balance.

## Correctness and migration risks

1. **Binary floating point:** `double` is used for entered amounts, aggregation, category totals, margins and report values. The UI does not collect or preserve a currency code or explicit scale.
2. **Currency ambiguity:** both report screens and the entry form hard-code a dollar symbol. There is no evidence that the sample values are USD or that historical values have a defined currency.
3. **Revenue classification:** the P&L provider adds every income transaction to revenue, including the `investments` category. It classifies expenses as COGS only when the category is exactly `costOfGoodsSold`; all other expenses become operating expenses. These are demonstration rules, not an approved accounting mapping.
4. **Cash-flow semantics:** daily and cumulative values are derived from generic income/expense rows, with the cumulative series initialized at zero. No opening cash balance, account scope or non-cash classification exists.
5. **Date boundary:** the filtered provider uses `transaction.date.isAfter(dateRange.start)`, excluding a transaction exactly at the start timestamp. The end boundary is implemented by comparing against the day after the selected end date. This should not be copied as a fiscal-period contract.
6. **No durability:** notifier changes disappear when the process/provider state is recreated. There is no persistence port or database schema in this source tree.
7. **Demo data:** five sample transactions are created on every notifier initialization using the current clock. They are not user records and must never be migrated as real financial history.
8. **Incomplete UI controls:** sort/filter menu entries other than newest-first are placeholders. Do not preserve them as supported behavior without an explicit product requirement.
9. **No test coverage:** the folder has no test suite, fixtures, serialization contract or migration tests.

## Consumer and composition trace

- Repository searches for `CashFlowScreen`, `transactionProvider` and the legacy folder path returned no external in-repository code references.
- The legacy source defines a standalone `main()`; no repository host composition or route registration into these screens was established in this bounded inspection.
- No package manifest exists under `modules/finance/cash/`, so it is not an independently declared Dart package in this tree.
- No inbound package import/export/part consumer was found by the source search.

These observations do **not** prove that the folder is unused. Dynamic host wiring, external consumers, deployed copies and local exports/backups remain unknown. Do not delete it solely on the basis of search results.

## Existing canonical Finance Cash implementation

The repository already contains the intended replacement foundation. Do not create a second Cash domain or generic transaction package.

| Existing package | Established responsibility | Verified source/test evidence |
|---|---|---|
| `alhambra_finance_cash` | Flutter-independent `CashScope`, accountable `CashAccount`, immutable `CashMovement`, `CashCount`, exact Money and persistence ports. | Public domain barrel and account/movement tests. |
| `alhambra_finance_cash_application` | Host-context and actor authorization, permission checks, scoped orchestration and transactional application service. | Application authorization test proves denial occurs before unit-of-work invocation. |
| `alhambra_finance_cash_sqlite` | Optional SQLite adapter over host-injected `alhambra_data.Database`; scoped exact-money storage, revisions, idempotency, audit/outbox and transactional counts. | Adapter README documents rollback, replay/conflict, concurrency and persistence test coverage. |

The package READMEs explicitly keep POS register/cashier workflow in Commerce/POS, cash-accountability in Finance Cash, journal/ledger posting in Accounting, and payment execution in Payment. The Finance Cash application/SQLite README also explicitly defer count-variance approval, outbox delivery, POS shift-close mapping, settlement mapping, Accounting journals and legacy migration.

This means the legacy `cash/` source should not be copied into the existing Cash packages as-is. Its report UI may be considered later as presentation-only inspiration, but its calculations are not an authoritative reporting contract.

## Persistence and data disposition

No persistence implementation, database filename, table, serialized payload, local storage key, backup routine or export contract was found in the legacy `cash/` tree. The five sample records are initialized in code and held in memory.

Disposition:

- Do not migrate the sample rows.
- No existing durable dataset was established by this source inspection; deployed/local copies remain unverified.
- If an external host has persisted a compatible copy, inventory its exact schema, currency, dates, IDs and data provenance before any conversion.
- Do not map legacy `double` amounts into `ky_money` by guessing currency, scale or rounding.
- Do not map legacy income/expense categories directly into CashMovement kinds. First determine whether each record represents a cash receipt/disbursement, a non-cash revenue/expense recognition, an investment, a transfer or a reporting-only sample.
- Cash balances must be derived from approved, scoped Cash movements. P&L and cash-flow statements must be supplied by their respective governed reporting/accounting capabilities, not reconstructed from a generic cash-entry list.

## Ownership decision

- **Retain the current canonical packages:** `alhambra_finance_cash`, `alhambra_finance_cash_application` and `alhambra_finance_cash_sqlite`.
- **Classify `modules/finance/cash/` as legacy demo UI/report source only.** It is not canonical Finance Cash and is not a production-ready ledger or reporting capability.
- **Do not move it into Commerce/POS.** It contains no POS terminal, register, order or cashier workflow.
- **Do not merge it into Finance Cash domain/application packages.** It has no accountable cash-account or movement semantics.
- **Do not create a second reporting foundation** to preserve its generic maps and calculations. Revenue/profit-and-loss belong to Accounting/Reporting; accountable funds and physical cash belong to Finance Cash.

## Next gates

1. Verify whether any external host, deployed build, fork or local data export still uses the standalone `main_cash.dart` demo.
2. If there is no supported consumer and no retained user data, propose retirement of this demo source in a separate reviewed PR; this audit itself does not authorize deletion.
3. If its UI is still desired, rebuild it as an optional presentation/composition layer over typed, host-injected read models. Do not embed demo data, `double` arithmetic, USD defaults or financial policy in the UI.
4. Define separate read contracts for cash-account balances/counts, cash movement history, cash-flow statements and profit/loss statements. Do not collapse them into one transaction DTO.
5. Complete the M1 source/consumer/persistence graph for the remaining Finance legacy folders before broad consolidation.

## M1b acceptance

- [x] Inventory every tracked file in `modules/finance/cash/`.
- [x] Classify the actual transaction/report behavior and its semantic limits.
- [x] Check repository consumers and host composition using source search.
- [x] Compare the legacy folder against the existing canonical Finance Cash domain/application/SQLite packages.
- [x] Record monetary, currency, date-boundary, persistence and test risks.
- [x] Record non-destructive ownership and migration disposition.
- [ ] Verify external consumers, deployed copies and local data.
- [ ] Approve any retirement or presentation-only reuse in a separate change.
