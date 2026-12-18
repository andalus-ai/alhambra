# Transactional Commerce-to-Kitchen dispatch outbox (M4)

## Scope

M4 adds the host integration contract and a reusable leased dispatcher for the M2 Commerce-to-Kitchen batch. It does not introduce another Commerce order store, kitchen database, tenant resolver, broker or transport.

## Atomic acceptance boundary

The host implements KitchenOrderDispatchTransactionPort. One transaction must persist:
1. a unique idempotency claim keyed by trusted scope + batch idempotency key;
2. all station KitchenTickets from the accepted batch;
3. one KitchenOrderDispatchOutboxEvent.

The host supplies trusted scope from authenticated request/worker context, never from a client DTO. It computes a deterministic canonical payload fingerprint over all dispatch-relevant data (order ID/revision, routed station identity, line/product/menu IDs, quantities, modifiers, dietary tags, notes, service context and due time). Exact replays return original ticket/event IDs without re-emitting. Same key with a different fingerprint is an idempotency conflict.

## Delivery

KitchenOrderDispatchOutboxPort defines:
- atomic claims across workers with a bounded lease;
- lease-token conditional acknowledgement;
- lease-token conditional retry scheduling;
- bounded attempts and dead-letter outcome.

KitchenOrderDispatchOutboxDispatcher publishes at-least-once, applies bounded backoff, and never counts a stale lease acknowledgement as delivered. The downstream publisher/consumer must deduplicate by event ID because a process can crash after publish but before acknowledgement.

## Explicit non-goals / production gate

The package provides the contracts and transport-neutral dispatcher only. There is no concrete durable database adapter, transaction implementation, broker publisher, worker scheduler, migration, tenant authorization implementation or production host wiring in this change. A fake or in-memory implementation is not evidence of cross-process atomicity.

Before production activation, the host must provide and test:
- unique database constraints and transaction rollback for partial ticket/outbox writes;
- concurrent duplicate dispatch from multiple processes and scopes;
- crash/restart between commit, claim, publish and acknowledgement;
- lease expiry and stale-worker acknowledgement rejection;
- dead-letter inspection/replay with audited operator action;
- tenant/workspace isolation and canonical payload fingerprint stability.

## Validation

Added unit tests for immutable outbox event references, successful dispatch/acknowledgement, retry backoff, final-attempt dead-letter reporting and stale lease acknowledgement handling.

No Dart formatter, analyzer or Flutter test command was run in this GitHub-only workflow. CI/runtime validation remains required.
