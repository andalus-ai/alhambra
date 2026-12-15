# F&B Kitchen durable ticket actions M7

## Goal

Persist operator-driven Kitchen ticket stage changes without coupling the
storage-agnostic `ky_kitchen` domain package to SQLite or bypassing the
existing transition policy.

## Ownership and reuse

- Kitchen owns preparation ticket stages and operator action history.
- `KitchenTicketActionPlan` remains the canonical legal-transition policy.
- `KitchenTicketTransitionPort` is the domain persistence boundary.
- `SqliteKitchenDispatchStore` implements the port in the optional
  `ky_kitchen_sqlite` package.
- The host owns authentication, authorization, trusted scope, operator
  identity, command ID generation and board refresh/subscription.
- The legacy `KitchenBoardController` remains an in-memory presentation
  controller; this milestone does not silently change its synchronous API or
  claim that existing screens are wired to durable storage.

## Command semantics

Every command carries a stable command ID, ticket ID, action, expected stage,
expected state version, authenticated operator context and occurrence time.

The adapter executes the following under one SQLite `BEGIN IMMEDIATE`
transaction:

1. Resolve the ticket only inside the supplied trusted scope.
2. Return `duplicate` when the scoped command ID and command payload were already committed; reject reuse of that ID with a different payload as `idempotencyConflict`.
3. Compare expected stage and state version with the persisted ticket.
4. Apply the existing `KitchenTicketActionPlan`; illegal transitions return
   `unavailable`.
5. Compare-and-set the new stage and incremented state version.
6. Append the operator audit row containing action, previous/next stage,
   operator identity/role/station and UTC timestamp.
7. Commit the ticket update and audit row together.

A stale command returns the current ticket with `staleState`; it does not
mutate the ticket or append an audit record. A queued-ticket replacement from a
newer accepted Commerce revision increments the ticket state version, so an
operator command prepared against the replaced revision is rejected.

## Durable history

`listTicketActionHistory` is filtered by both trusted scope and ticket ID.
History is append-only at this boundary and ordered by ticket state version
(newest first). UI filters must be applied to returned records and must not
delete durable rows.

## Schema

Schema version 2 adds:
- `state_version` to `kitchen_ticket`, defaulting existing rows to version 0;
- `kitchen_ticket_action_audit`, uniquely keyed by `(scope_id, command_id)`;
- a scope/ticket/time index for history reads.

Version-1 M6 databases migrate in place inside a SQLite transaction. New
databases are created directly through the existing v1 schema step and then
migrated to v2.

## Security and limits

The adapter trusts `trustedScopeId` and operator context supplied by the host;
it is not an authorization boundary. The host must authorize every command,
bind the operator to the authenticated principal, and avoid accepting actor
identity from an untrusted widget request. SQLite encryption, backup/restore,
file access controls and database lifecycle remain host responsibilities.

No distributed transaction with Commerce is introduced. Accepted order
revisions remain Commerce-owned and dispatch remains governed by M2–M6.

## Validation

Focused tests cover durable stage changes, command replay, stale concurrent
commands, illegal transitions, scope isolation, operator audit fields and
invalidation of commands after a queued order revision is replaced. GitHub
Actions is the execution authority for formatting, analysis and test results;
do not claim checks passed until completed.