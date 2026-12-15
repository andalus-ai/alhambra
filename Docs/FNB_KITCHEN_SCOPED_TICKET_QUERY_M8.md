# F&B Kitchen scoped ticket query M8

## Goal

Expose durable ticket reads through a storage-agnostic contract so a host can
compose kitchen boards without depending on the SQLite implementation.

## Changes

- Add `KitchenTicketQueryPort` to `ky_kitchen`.
- Require a host-resolved `trustedScopeId` for every query.
- Support optional `orderId` and `stationId` filters.
- Implement the port in the optional `SqliteKitchenDispatchStore` using
  parameterized predicates and deterministic ordering.
- Preserve existing `listTickets(trustedScopeId, orderId)` call sites.

## Ownership and security

- Kitchen owns preparation ticket read models and ticket lifecycle.
- Commerce remains the source of accepted orders and commercial truth.
- The host resolves and authorizes tenant/workspace scope before querying.
- A scope string is not an authorization credential.
- The query port does not provide subscriptions, polling policy, routing,
  caching or UI state. Those remain host composition responsibilities.
- The SQLite adapter remains optional; other hosts may implement the same port
  using PostgreSQL or another persistence technology.

## Host integration contract

A host may query by scope, optionally narrow by order or station, then pass the
result to `KitchenBoardController.updateData`. Hosts must guard stale async
responses when the active scope or selected station changes. Live updates and
refresh lifecycle should be introduced at the host boundary rather than by
adding a database or realtime dependency to `ky_kitchen`.

## Compatibility

The existing `listTickets` API is extended only with an optional named
`stationId` parameter. Existing callers remain source-compatible. No schema
migration is required.

## Validation status

This milestone adds the contract and adapter implementation. Formatting,
analysis, tests and host integration remain to be executed and reported by CI;
no passing result is claimed here.
