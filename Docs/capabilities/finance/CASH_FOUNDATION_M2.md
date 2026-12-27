# Finance Cash Foundation M2

**Status:** Initial domain contracts and persistence ports implemented additively. No production adapter or application coordinator is claimed.  
**Owner:** Finance Cash capability  
**Depends on:** Cashier/POS ownership baseline M0 and source audit M1; shared exact Money contract in ky_money.

## Decision

Establish an independently composable Finance Cash capability. It owns accountable cash/funds accounts, immutable cash movements, physical counts and variance evidence. It does not absorb the POS cashier workflow or create a second accounting ledger.

- Commerce/POS owns terminals, register configuration, cashier interactions, operational cash sessions, tender presentation, orders and shift lifecycle.
- Finance Cash owns cash-account identity, accountable receipts/disbursements/transfers/adjustments, physical counts, cash variance and reconciliation evidence.
- Accounting owns journal construction, posting, ledger and accounting-period controls.
- Payment owns provider execution and payment-method contracts. A callback or payment attempt is not settlement evidence.
- The host translates a versioned POS shift-close or settlement fact into a Finance Cash source reference. POS remains usable without Finance.

## Package boundary

Package: modules/finance/alhambra_finance_cash  
Public import: package:alhambra_finance_cash/alhambra_finance_cash.dart  
Dependency: ky_money only. No Flutter, Riverpod, POS, Commerce, Payment, Accounting UI, database or host dependency.

The package is a domain contract, not a plugin and not a complete deployable feature.

## Domain invariants

### Scope and accounts

Every authoritative record carries trusted tenant and legal-entity scope. Scope values are resolved by the host; they do not grant authorization.

A CashAccount is an accountable funds location with a currency, kind, lifecycle status and optimistic-concurrency revision. Its balance is derived from accepted movements and is never a mutable account field. The account kind distinguishes physical drawers, petty-cash funds, bank accounts and clearing accounts.

### Movements

CashMovement is immutable and has a positive exact Money amount. Direction is represented by account identity:

- opening balance: destination account only, recorded as the first immutable funding movement;
- receipt: destination account only;
- disbursement: source account only;
- transfer: distinct source and destination accounts;
- adjustment: exactly one account and explicit increase/decrease direction.

A transfer is one logical movement and must atomically affect both accounts. Both accounts must be active, within the same tenant/legal entity and use the same currency. FX is a separate capability/workflow, never implicit in a transfer. A correction appends a compensating movement; it never edits or deletes history.

Every movement carries a stable source system/type/ID/version, an idempotency key, actor, reason, occurrence time and record time. The durable adapter must reject idempotency-key reuse with a different canonical payload.

### Physical counts

CashCount captures expected and physically counted balances against a specific account revision. Both values are non-negative and share currency. Variance is counted minus expected: positive is overage, negative is shortage. The count is immutable evidence; review/approval is a subsequent workflow and must not rewrite the count.

### Persistence port

CashUnitOfWork and CashTransaction define the required durable boundary, including account creation and audited lifecycle transitions. Account codes are unique within a legal entity; active accounts may be suspended or closed, suspended accounts may be reactivated or closed, and closed accounts are terminal. Closing requires a zero balance and the account identity is never reused. A production implementation must:
1. Resolve account and balance snapshots under trusted tenant/legal-entity scope.
2. Require expected revisions for every affected account and reject stale writes.
3. Serialize competing writes for overlapping accounts, including transfers.
4. Atomically persist movement, source idempotency, immutable audit evidence and required outbox event.
5. Return success only after commit; roll back every part on failure.
6. Treat same-key/same-payload retry as a replay and same-key/different-payload as a conflict.
7. Fail closed on missing scope, account, authorization, schema, corruption or unavailable durable storage.

These are adapter acceptance requirements, not guarantees proven by the interface alone.

## Implementation included

- Flutter-independent Dart package and deliberate public barrel.
- CashScope, CashAccount, CashMovement, CashSourceReference and CashCount.
- Exact Money dependency; no double monetary fields.
- CashUnitOfWork/CashTransaction ports with consistent balance snapshots and optimistic revisions.
- Unit tests for account lifecycle, movement direction, transfers, positive amounts, count variance, currency mismatch and negative physical counts.

## Not included / next gates

- Application command coordinator and authorization policy.
- Durable SQLite adapter and schema migrations.
- Atomic audit/idempotency/outbox implementation and replay/recovery.
- Count review/approval, variance disposition and accounting mapping.
- Versioned POS shift-close/settlement evidence contract and host adapter.
- Cash reporting/read models, bank reconciliation and cash forecasting.
- Migration of legacy cash.dart providers, double-based transactions or local demo data.

Do not delete or rewrite modules/finance/cash or ky_cashier during this milestone. Their import/export, provider/route, persistence and consumer graphs plus installed local databases/backups remain migration gates.

## Validation status

The repository connector was used to add source and test files. A local Dart/Flutter SDK and repository checkout were not available in this execution, so dart format, dart analyze, dart test and architecture/catalog scripts were not run. CI must execute those checks before merge.
