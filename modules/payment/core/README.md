# Alhambra Payment Core

Pure-Dart, provider-neutral payment contracts. Depends only on Finance's canonical `ky_money`.

## Owns

- Safe saved payment-method metadata and its repository port.
- Instrument metadata for tokenized/external payment instruments.
- Immutable payment attempt snapshots and exact Money amounts.
- Payment request and host-injected `PaymentGateway` port.
- Explicit payment-attempt transition policy.

## Does not own

Wallet balances/ledger, accounting postings, card tokenization, raw payment credentials, provider SDKs, HTTP, persistence, tenant identity, authorization or durable idempotency enforcement.

## Verification

From this directory run `dart pub get`, `dart format --output=none --set-exit-if-changed lib test`, `dart analyze` and `dart test`.
