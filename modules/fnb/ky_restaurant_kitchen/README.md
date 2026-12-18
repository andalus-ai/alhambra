# ky_restaurant_kitchen

Optional integration contracts connecting Restaurant service sessions to
Kitchen preparation tickets.

## Ownership boundaries

- Restaurant owns restaurant identity, reservations, tables and service
  sessions.
- Commerce owns accepted orders, order lines, amendments and order revisions.
- Kitchen owns preparation tickets, stations, stages, handoff and preparation
  history.
- This package owns only the cross-capability references and mapping into the
  shared, vertical-neutral `FnbServiceContext`.

The package depends only on `ky_fnb_core`; it does not force Restaurant UI or
Kitchen UI dependencies into each other. A host application composes the
contracts with its Commerce order-to-ticket mapper and persistence/outbox
workflow.

## Flow

1. Resolve an authorized Restaurant service session and its optional table and
   reservation references in the host.
2. Read the accepted Commerce order and its current revision.
3. Build `RestaurantKitchenContext` for the session/order and use
   `toFnbServiceContext()` when constructing Kitchen tickets.
4. Create a `RestaurantKitchenTicketLink` for each resulting ticket, retaining
   the order revision used to create it.
5. Persist the order/session/ticket relationship atomically where possible;
   otherwise use an idempotent outbox/saga with reconciliation.
6. Route later order amendments by stable order-line identity and revision.
   Never overwrite an in-progress Kitchen ticket silently; use the Kitchen
   command/transition policy and preserve preparation audit history.

## Optional references

Table, reservation and course IDs are nullable. Walk-in orders, counter
service, takeaway and cloud-kitchen workflows do not need table or reservation
records. Course firing is a host workflow decision; a course reference alone
must not implicitly start preparation.

## Example

```dart
final context = RestaurantKitchenContext(
  restaurantId: restaurantId,
  serviceSessionId: session.id,
  orderId: acceptedOrder.id,
  tableId: session.tableId,
  reservationId: session.reservationId,
  courseId: selectedCourseId,
  guestName: guest.displayName,
  partySize: session.partySize,
);

final serviceContext = context.toFnbServiceContext();
// Pass serviceContext to KitchenTicket.serviceContext.
```

## Deliberate exclusions

No table/session repository, order API, ticket persistence, transaction
coordinator, automatic course firing, reservation lifecycle, UI, realtime
transport or authorization implementation is included. These remain host
responsibilities. See `Docs/FNB_RESTAURANT_KITCHEN_INTEGRATION_M11.md`.
