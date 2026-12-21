# Alhambra Finance Wallet

A framework-independent Finance capability for wallet account read models and
exact-money transaction contracts.

## Ownership

- Finance owns wallet accounts, balances, posted movements and transaction
  history.
- Reuse `modules/finance/ky_money` for every monetary value. Do not use
  `double` for balances, transaction amounts or thresholds.
- Payment owns payment instruments, payment attempts, provider integrations
  and settlement orchestration. A wallet transaction may reference a payment,
  but a saved card/QRIS/bank account is not a wallet ledger entry.
- Mobility/Ride requests a fare/payment operation through an application port;
  it does not own wallet balance or post ledger movements.
- UI, persistence, authorization, tenant context, concurrency control and
  posting remain outside this package.

## Contract scope

- `WalletAccountSnapshot`: immutable balance and recent-transaction read model.
- `WalletTransaction`: immutable signed exact-money movement with a typed
  financial kind and optional external reference.
- No ledger posting API is exposed. A client-side package must not be treated
  as authority to create funds or alter balances.

## Integration status

Passenger's current wallet remains a demo/local-storage implementation using
floating-point amounts. It is intentionally not wired to this package yet:
M4 must introduce an explicit, tested legacy-data migration and UI adapter.
Existing SharedPreferences keys and JSON shapes must remain readable until
migration and rollback behavior are proven.

The separate `modules/finance/ewallet/ewallet.dart` is a standalone visual
sample application, not a reusable wallet domain package. It is not imported
or promoted as the canonical wallet implementation.

See [Passenger Wallet migration M4](../../../Docs/architecture/MOBILITY_PASSENGER_EXTRACTION_M4.md) for the schema and activation boundary.\n\n## Verification

Run `dart pub get`, `dart format --output=none --set-exit-if-changed lib test`,
`dart analyze` and `dart test` from this package.
