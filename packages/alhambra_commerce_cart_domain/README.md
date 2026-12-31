# Alhambra Commerce Cart Domain

A Flutter-independent, pure-Dart contract package for the independently
composable Commerce Cart capability.

## Ownership boundary

Cart owns cart lifecycle, line identity, Product/variant references,
quantities, selected line attributes and aggregate revision.

Cart does **not** own Product master data, price or Money, tax, promotions,
inventory availability/reservations, customer identity, checkout, payment,
orders, fulfillment, persistence or authorization. Product identifiers are
references only. A host may compose Cart without Checkout, Payment, Order,
POS or F&B.

No amount or total is calculated here. Price and totals are separate,
host-owned quotes/projections and must not be represented as floating-point
values or display labels treated as authoritative amounts.

## Contracts

- Immutable CartSnapshot and CartLineSnapshot protect collection boundaries.
- Line IDs are unique within a snapshot; quantities must be positive.
- Commands carry expected aggregate revision and idempotency key.
- CartQueryPort and CartCommandPort are host-injected ports.
- Caller DTOs carry no tenant, workspace, principal or authorization scope.

Concrete implementations must atomically enforce revision checks, trusted
scope and authorization. They must return the original outcome for identical
idempotent replays and reject key reuse with a different canonical payload.
Durable audit and outbox effects belong in the owning application/adapter
transaction. Interface definitions alone do not provide these guarantees.

The implementation must define a deterministic add-line matching policy for
repeated Product/variant/attribute combinations and document it as part of
its application contract. This domain package deliberately does not impose
persistence or line-merging policy.

## Dependencies

Pure Dart only. No Flutter, Riverpod, ky_core, Product package, Finance Money
package, database, network client or plugin runtime dependency.

## Validation

Run from this directory:

```sh
dart format --output=none --set-exit-if-changed .
dart analyze
dart test
```
