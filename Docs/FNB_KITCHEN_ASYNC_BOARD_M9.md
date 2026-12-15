# F&B Kitchen async board integration M9

## Goal

Connect the existing in-memory board controller to the durable M8 query and
transition ports without changing the synchronous controller contract.

## Changes

- Add `KitchenBoardAsyncCoordinator` as a separate host-composed lifecycle
  object.
- Load the currently selected station scope through `KitchenTicketQueryPort`.
- Discard obsolete async responses after a later refresh, station change or
  disposal.
- Preserve the existing local handoff-verification guard before dispatching
  operator actions through `KitchenTicketTransitionPort`.
- Send host-generated commands with the current ticket stage and state version.
- Refresh persisted tickets after every returned transition outcome to
  reconcile duplicate, stale and successful actions.
- Expose idle/loading/refreshing/loaded/error states, action-in-progress and
  the latest durable transition result.
- Preserve the existing synchronous `KitchenBoardController` for in-memory,
  offline and legacy consumers.

## Ownership and security

The host owns authentication, authorization, trusted scope resolution,
idempotency-key generation, operator identity, persistence implementation,
routing and realtime subscriptions. The coordinator treats `trustedScopeId`
as a partition selector supplied by the host, not as proof of authorization.
The command factory must create a fresh idempotency key per operator intent
and attach the authenticated operator context.

The durable adapter remains authoritative for legal transitions and
optimistic concurrency. UI validation is advisory only.

## Limitations

This coordinator provides explicit refresh, not polling or realtime transport.
Hosts should invoke refresh on initial entry, reconnect and relevant lifecycle
events, or compose their own subscription adapter. It does not fetch durable
audit history yet; that is a separate follow-up so the read lifecycle remains
small and independently testable.

## Validation

Focused tests cover out-of-order refresh responses and durable action
reconciliation. CI must run formatter, analyzer and package tests before merge.
