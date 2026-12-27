# Alhambra Finance Cash

A product-neutral, Flutter-independent Cash capability contract. This package
owns accountable cash/funds accounts, immutable movements, physical counts and
the persistence transaction boundary. It does not own cashier screens, POS
registers, payment execution, bank-provider integration or the general ledger.

## Ownership

- **Commerce/POS** owns terminals, operational cash sessions, cashier workflows,
  order checkout, tender presentation and POS shift-close evidence.
- **Finance Cash** owns accountable cash accounts, receipts, disbursements,
  transfers, adjustments, physical counts and cash variance evidence.
- **Accounting** owns journal construction, posting, ledger balances and
  accounting-period controls.
- **Payment** owns payment-provider execution and payment-method contracts.
- The host maps POS shift-close and settlement evidence into versioned Cash
  source references. A POS order outbox event or payment callback alone is not
  proof of settled cash.

A POS-only composition must not depend on this package. Finance Cash must not
depend on POS or Commerce.

## Exact monetary model

Every amount uses ky_money and carries currency identity. Movement amounts
are positive; direction is explicit through source/destination account IDs.
Cross-currency transfers require a separately governed FX workflow and are not
accepted as one same-currency cash transfer. No double, implicit rounding or
currency inference is allowed.

## Domain contracts

- CashScope carries tenant and legal-entity identity resolved by trusted host
  context. It is not an authorization token.
- CashAccount defines an accountable funds location and revision; balance is
  derived from accepted movements, not mutated on the account record.
- CashMovement is immutable. Opening balance, receipts, disbursements, transfers and
  adjustments have distinct directional invariants. Opening balance is a distinct
  first funding movement, not a mutable account field. Corrections append
  compensating movements; existing movements are never edited or deleted.
- CashCount records expected and physically counted balances against an
  account revision. Variance is counted minus expected; positive is overage and
  negative is shortage.
- CashUnitOfWork / CashTransaction define the required durable boundary.
  Movement, idempotency, audit and outbox evidence must commit atomically.
  Expected account revisions protect against lost updates and concurrent
  transfers. Replayed idempotency keys must match the original canonical
  payload; mismatched reuse is a conflict.

## Persistence status

The optional `alhambra_finance_cash_sqlite` adapter now provides a durable
SQLite implementation over `alhambra_data.Database`, including scoped accounts,
exact signed entries, idempotency, append-only audit/outbox, transactional counts
and rollback/concurrency tests. It is still not a complete production feature:
application authorization, variance approval, outbox delivery/recovery, POS
settlement mapping, Accounting integration and host-specific backup/platform
qualification remain separate gates. See the [M2B adapter record](../../../Docs/capabilities/finance/CASH_FOUNDATION_M2B.md).

## Usage

Import alhambra_finance_cash and ky_money. Construct CashScope from trusted
host context and create monetary values with Money using an explicit currency.
The host injects a CashUnitOfWork implementation.

The domain package is not a published plugin. Persistence is optional and is composed through the separate SQLite adapter or another host-provided `Database` implementation.
