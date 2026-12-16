# Supply Chain Inventory M30 — fulfilled reservation lifecycle

## Decision

A reservation whose fulfillment ledger records a complete fulfillment is terminal and must be exposed as `fulfilled`, not `active`. The domain status now includes `active`, `fulfilled` and `released`.

## Compatibility

Schema v5 constrains the legacy reservation row to `active` or `released`. This milestone deliberately avoids a table rebuild: the SQLite reservation adapter derives `fulfilled` and `fulfilledAt` from the canonical fulfillment header (`is_complete = 1`). The fulfillment ledger remains the source of truth; no duplicate completion flag is written to the reservation row.

## Rules

- Complete fulfillment is terminal.
- A fully fulfilled reservation cannot be released or consumed again.
- Partial fulfillment remains active and can release only the unfulfilled remainder.
- Release and fulfillment remain transactionally protected by the shared SQLite database.
- The completion timestamp is taken from the committed fulfillment's recorded timestamp.

## Validation

A domain test validates the fulfilled status contract. The SQLite integration test verifies complete fulfillment projection on idempotent reservation replay and rejects release without adding idempotency or side-effect rows. Run formatter, analyzer and all Inventory package tests on the supported Flutter/Dart SDK before production use.
