# F&B Restaurant and Kitchen Integration (M11)

## Decision

Introduce `ky_restaurant_kitchen` as an optional composition package. It
depends on the vertical-neutral `ky_fnb_core` only. Neither
`ky_restaurant` nor `ky_kitchen` imports the other, avoiding a dependency
cycle and preserving standalone installation choices.

## Aggregate ownership

| Capability | Owns |
|---|---|
| Restaurant | Restaurant, table, reservation, service session, guest seating |
| Commerce | Order, order line, accepted order revision, amendment |
| Kitchen | Preparation ticket, station, stage, handoff, preparation history |
| Integration | Cross-capability references and context mapping only |

## Contracts

- `RestaurantKitchenContext` requires restaurant, service-session and order
  IDs. Table, reservation and course references are optional.
- `toFnbServiceContext()` maps only guest-facing, vertical-neutral context
  into `ky_fnb_core`. Restaurant-specific identifiers do not leak into the
  Kitchen domain model.
- `RestaurantKitchenTicketLink` links a ticket to its restaurant session and
  source order revision. It does not own or mutate either aggregate.

## Operational invariants

- Resolve and authorize the service session and order in the host before
  constructing integration context. IDs are references, not authorization.
- Create links from accepted Commerce orders, not draft carts.
- Persist order-to-ticket links idempotently; use an outbox/saga when a single
  transaction cannot cover the participating stores.
- Keep source order-line IDs and order revision on the Kitchen ticket/link so
  amendments can be reconciled against the exact source.
- Never silently replace an in-progress ticket when an order changes. Apply
  explicit Kitchen commands, preserve action history and surface conflicts.
- A course reference does not itself fire a course. Host policy decides when
  to release course lines to preparation.
- Table and reservation references are optional for walk-in, takeaway,
  counter-service and cloud-kitchen workflows.

## Non-goals

This milestone does not add table/session persistence, Commerce APIs, ticket
creation orchestration, transaction management, authorization, UI, course
firing automation or realtime adapters. These are host integration concerns
to be implemented against the application's actual storage and command
contracts.

## Validation

Run `dart format`, `flutter analyze` and `flutter test` for
`modules/fnb/ky_restaurant_kitchen`. Add host-level integration tests for
duplicate order events, amendments during preparation, session closure,
course release and transactional outbox recovery.
