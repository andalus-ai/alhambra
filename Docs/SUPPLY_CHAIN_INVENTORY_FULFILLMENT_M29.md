# Supply Chain Inventory M29 — SQLite reservation fulfillment

## Implementation

The SQLite adapter consumes only the original reservation's remaining allocations, in allocation order. Each fulfillment decreases on-hand and reserved coefficients by the same exact quantity, increments the lot revision, and appends a canonical `issue` movement. Fulfillment headers, allocation history, idempotency, audit and outbox are persisted atomically.

Partial fulfillment is supported. Reservation release now subtracts prior fulfilled quantities and releases only the remaining reserved amount.

## Schema

Schema v5 adds fulfillment header, allocation-history and idempotency tables. Existing lot, reservation and movement records are preserved.

## Boundaries

The host owns database lifecycle, trusted scope and authorization. Outbox events are persisted but not dispatched. Picking, shipping confirmation, partial cancellation and cross-warehouse transfers remain separate workflows.

## Validation required

Run formatting, analyzer and all package tests on the supported Flutter/Dart SDK. Add/verify migration, partial/full fulfillment, replay/conflict, release-after-partial, over-fulfillment, rollback, restart and competing-connection coverage before production adoption.
