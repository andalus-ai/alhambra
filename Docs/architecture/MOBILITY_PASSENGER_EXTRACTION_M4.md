# Passenger / Finance Wallet migration — M4

## Objective

Add an opt-in, versioned migration path from Passenger's legacy local demo
wallet to Finance's exact-money contract without silently rounding values or
discarding the old payload.

## What is implemented

- `LegacyWalletMigration` converts legacy whole-IDR amounts into canonical
  `ky_money` Money JSON (`currency`, string `coefficient`, integer `scale`)
  inside schema version 1.
- Wallet balance, auto-top-up threshold and every transaction amount are
  converted. Transaction labels, IDs, timestamps and transaction kinds are
  retained/mapped explicitly.
- Safe whole-number legacy doubles are accepted only within IEEE-754's safe
  integer range. Fractional, non-finite, unsafe or non-numeric amounts fail
  closed. No rounding mode is guessed.
- Unknown transaction types, malformed dates, missing required fields and
  negative balances/thresholds fail with a format error.
- `PassengerWalletStorageMigration` writes `wallet_state_v1`, reads it back,
  then writes `wallet_migration_v1`. The original `wallet_state` remains
  untouched as a rollback copy. A partially completed write can be retried.
- Payment-method JSON has a separate versioned copy path:
  `passenger_payment_methods_v1` and its own completion marker. The original
  `wallet_payment_methods` key is retained.

## Deliberate activation boundary

This PR adds migration primitives and tests; it does **not** automatically run
migration on app startup, replace the current wallet repository, or switch
payment-method reads/writes. That activation is intentionally held until
storage tests pass on supported Android/iOS devices and the application has
an explicit rollback/restore path. The old app remains compatible with its
existing keys.

The current local wallet is a demo store, not a server ledger. Migrating it
does not create an authoritative balance, payment authorization, settlement,
or production stored-value service. Stripe still requires a trusted backend
PaymentIntent endpoint.

## Payment ownership

Payment methods are not wallet transactions. This milestone copies their
stored JSON into a separate key and schema, but does not yet move the model,
repository interface or provider into a dedicated Payment capability. That
is the next Payment extraction milestone after the data boundary is validated.

## Verification

- Finance Wallet unit tests cover integer IDR conversion, safe-double bounds,
  fractional/unsafe/non-finite rejection, invalid transaction types/dates,
  negative values and source immutability.
- Passenger tests use the SharedPreferences mock to cover write/read-back,
  rollback-key retention, idempotence, invalid payload failure and separate
  payment-method migration.
- The existing Mobility CI workflow runs Flutter analyze, tests and Android
  debug build when Passenger files change. Device-level storage behavior is
  still required before enabling migration automatically.
