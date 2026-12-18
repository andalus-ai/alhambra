# Commerce-to-Kitchen dispatch contract (M2)

## Purpose

Connect Commerce's accepted sale order to Kitchen's preparation workflow
without making either capability own the other's domain. This is a host
composition boundary, not a new order engine or persistence implementation.

## Ownership

- Commerce remains authoritative for sale order, order lines, pricing, totals,
  checkout and commercial lifecycle.
- Payment remains authoritative for payment authorization and outcomes.
- Customer remains authoritative for customer identity and master data.
- F&B Menu maps a sellable Commerce product to its food-service menu identity.
- Kitchen owns station-routed preparation tickets, firing, pacing and handoff.
- The host owns authorization, trusted tenant/workspace scope, concrete
  Commerce readers, menu/station routing, persistence, retries and outbox.

## Contract added

The Kitchen package now exposes:

- `AcceptedCommerceOrderSnapshot`: host-mapped accepted order identity,
  revision, customer display label, due time and routed lines. It deliberately
  contains no price, total, payment or customer-master entity.
- `KitchenOrderLineSnapshot`: source line/product identity, F&B menu item,
  quantity, station routing, modifiers, dietary/allergen tags and notes.
- `KitchenOrderDispatchBatch.fromAcceptedOrder`: deterministic grouping into
  one preparation ticket per station.
- `KitchenOrderDispatchPort`: host-owned durable dispatch boundary.
- `KitchenTicketItem` source references and `KitchenTicket.sourceOrderRevision`
  to retain traceability back to the accepted commercial order.

The mapper does not depend on Commerce private implementation or plugin UI.
The host adapts the real Commerce order API to these snapshots and resolves
F&B menu/station routing before calling the mapper.

## Idempotency and consistency requirements

The idempotency key is stable for the same Commerce order ID and revision.
Ticket IDs are stable per order and station, so a later order revision can
update the existing preparation work rather than silently create a second
station ticket.

A concrete `KitchenOrderDispatchPort` implementation MUST:

1. Derive tenant/workspace/principal scope from authenticated host context.
2. Atomically claim the idempotency key and persist the dispatch result.
3. Return the original ticket IDs for an exact replay.
4. Reject reuse of an idempotency key with a different payload.
5. Persist tickets and the idempotency result in one transaction, or use a
   transactional outbox with equivalent replay guarantees.
6. Handle order revision updates explicitly; do not silently overwrite a
   ticket already in firing, plating, ready or served state.
7. Define cancellation/amendment behavior as explicit commands and audit
   events rather than interpreting a missing line as an implicit delete.
8. Preserve dietary/allergen context and line identity across every retry.

The package currently provides the DTOs, deterministic mapper, interface and
unit tests. It does NOT provide durable storage, an event subscriber, a
Commerce service implementation, tenant authorization or an outbox relay.

## Validation

The new tests cover station grouping, stable ticket IDs, same-revision retry
identity, revision-specific idempotency keys, source-line identity, product
references, modifiers, dietary tags, notes and invalid input rejection.

No local Dart formatter, Flutter analyzer, Flutter tests or host integration
test has been run in this GitHub-only environment. These checks remain required
before this milestone is considered runtime-verified.
