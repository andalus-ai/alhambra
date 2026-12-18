# F&B Kitchen host acceptance M5

## Goal

Provide one reusable composition entry point between an authenticated Alhambra
host, an already-accepted Commerce order revision, and the host-owned atomic
kitchen dispatch transaction.

## Implemented

- `KitchenOrderDispatchAcceptanceService` accepts an
  `AcceptedCommerceOrderSnapshot` only as a post-Commerce-acceptance input.
- It rejects empty or non-canonical trusted-scope/fingerprint values before
  invoking persistence.
- It maps the accepted order using the existing deterministic
  `KitchenOrderDispatchBatch.fromAcceptedOrder` mapping.
- It delegates one transaction request to
  `KitchenOrderDispatchTransactionPort`, preserving committed, duplicate and
  idempotency-conflict outcomes.
- It normalizes the event timestamp to UTC.
- It is exported from the `ky_kitchen` public barrel and has focused
  composition tests.

## Host integration sequence

1. Commerce commits the accepted order revision. Do not dispatch draft,
   declined, voided or otherwise unaccepted orders.
2. The authenticated application host resolves tenant/workspace/principal
   scope from its trusted request context. Never read this value from the
   order snapshot, widget state, route parameter or client-supplied payload.
3. The host adapter maps Commerce order lines into
   `AcceptedCommerceOrderSnapshot`, including stable source line/product/menu
   IDs, quantities, modifiers, dietary/allergen tags, notes, service context,
   and the host-resolved kitchen station.
4. The host computes a deterministic fingerprint over every field that can
   change the generated preparation tickets or dispatch meaning. Use a
   versioned canonical serialization and a cryptographic digest. Do not hash
   Dart `toString()`, unordered map output or localized display formatting.
5. The host calls `KitchenOrderDispatchAcceptanceService.accept` with the
   trusted scope, fingerprint and accepted snapshot.
6. The host transaction implementation atomically claims
   (trusted scope, idempotency key), persists every station ticket, and writes
   one outbox event. It compares fingerprints on key reuse: exact replay
   returns original IDs; changed payload returns conflict.
7. A separately scheduled host worker claims outbox rows with leases, publishes
   at least once, and acknowledges/retries only with the active lease token.
   Downstream consumers deduplicate by event ID.

## Ownership and non-goals

- Commerce remains authoritative for accepted order state and revision.
- Kitchen owns preparation tickets and their lifecycle.
- The application host owns authentication, authorization, tenant/workspace
  scope, station routing, canonical serialization, database transactions,
  durable outbox storage, worker scheduling and transport.
- Payment, Inventory and Finance remain separate owners. Dispatch does not
  capture payment, reserve/consume stock or post accounting entries.
- This milestone does not introduce a database dependency, a second order
  repository, an in-memory production fallback, or a broker implementation.

## Revision safety

The M3 `KitchenOrderRevisionPlan` remains the conservative policy surface.
The concrete host transaction must load/lock current tickets and enforce that
policy inside the same transaction as the idempotency claim and writes. Do not
make a decision from a stale pre-transaction read. Queued older tickets may
only be replaced under the documented policy; in-progress, closed and legacy
tickets require explicit operator review. Missing stations/lines in a newer
revision are not implicit cancellations.

## Production acceptance gates still open

This repository does not currently expose a concrete F&B host database adapter
or authenticated host runtime wiring to integrate here. Before production
enablement, a host must prove:

- database uniqueness for scoped idempotency claims under concurrent workers;
- atomic rollback across claim, all tickets and outbox row;
- canonical fingerprint stability across process versions and deployments;
- exact replay returns original ticket/event IDs without duplicate publication;
- same key with changed payload is rejected;
- tenant/workspace isolation and authorization are enforced server-side;
- revision policy is applied against locked persisted tickets;
- crash/restart recovery, lease expiry, stale acknowledgement and dead-letter
  replay work across multiple processes;
- consumer idempotency by event ID.

## Validation

Focused tests cover coordinator mapping, trusted input validation, UTC event
time normalization and preservation of transaction outcomes using a test fake.
They do not prove database durability, concurrent transaction behavior,
authorization, worker scheduling or broker delivery. Dart format, Flutter
analyze and Flutter tests must run in CI; no local Flutter/Dart runtime was
available in this GitHub-only implementation workflow.
