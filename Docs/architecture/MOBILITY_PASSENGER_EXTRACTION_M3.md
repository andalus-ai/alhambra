# Passenger / Finance Wallet extraction — M3

## Objective

Establish Finance as the canonical owner for wallet account and transaction
contracts without prematurely changing Passenger's persisted data or treating
a demo repository as a production ledger.

## Source audit

Inspected Passenger's wallet model, provider, repository, local storage
boundary and payment gateway, alongside Finance's `ky_money` and legacy
`ewallet.dart` sample.

| Existing concern | M3 decision |
|---|---|
| Wallet balance and posted movements | Finance Wallet capability |
| Wallet transaction amount stored as `double` | Replace with canonical `ky_money` Money at the domain boundary |
| Wallet account snapshot | Finance Wallet read model |
| PaymentMethod (cash/card/bank transfer/QRIS/wallet/corporate) | Payment capability; not wallet-owned |
| Stripe PaymentIntent / provider gateway | Payment adapter/application boundary; never inside wallet domain |
| Auto-top-up preference/threshold | Policy + Payment orchestration; not a direct balance mutation |
| Passenger Riverpod providers and screens | Host presentation/composition |
| Passenger SharedPreferences repository | Demo/local adapter only; retain until explicit migration |
| `modules/finance/ewallet/ewallet.dart` | Standalone UI sample, not canonical domain code |

## New package

Add `modules/finance/wallet` as `alhambra_finance_wallet`:

- Pure Dart, independent of Flutter, Passenger, Riverpod, local storage and
  provider SDKs.
- Depends on existing `modules/finance/ky_money`; no duplicate Money type.
- Defines immutable `WalletAccountSnapshot` and signed
  `WalletTransaction` read contracts.
- Validates non-negative snapshot balance and transaction currency
  consistency; transaction collections are defensively immutable.
- Does not expose posting, minting, debit, top-up or balance mutation APIs.
  Trusted Finance services remain responsible for ledger writes.

## Compatibility and migration safety

Passenger currently persists `wallet_state` and `wallet_payment_methods`
through SharedPreferences. Its wallet model stores balance, threshold and
transaction amounts as JSON numbers (decoded to `double`). Payment methods
share the wallet repository despite being a separate domain.

M3 deliberately leaves these keys, JSON shapes, models, providers and screens
unchanged. Do not coerce legacy floating-point values into exact Money silently.
M4 must define a versioned migration that:
1. Reads legacy values without data loss and validates integer IDR assumptions.
2. Writes a versioned exact-money representation using canonical currency,
   coefficient and scale fields.
3. Preserves rollback/backup behavior and the existing key until migration
   verification is complete.
4. Separates payment-method persistence from wallet-account state.
5. Tests malformed, fractional, missing and partially migrated records.

No existing production ledger or backend wallet API was found in the reviewed
Passenger integration. The Passenger repository is a local demo adapter, and
the Stripe client still has an unimplemented backend client-secret call.

## Non-goals

- No claim of production wallet, stored-value regulation compliance or
  authoritative balance.
- No payment method/provider extraction in this milestone.
- No server API, persistence adapter, tenant authorization or ledger posting
  implementation.
- No deletion or renaming of Passenger compatibility keys.

## Verification

The package includes focused Dart tests. Add a package CI workflow in this
milestone; Passenger migration and integration checks belong to M4.
