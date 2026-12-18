# Commerce Ordering Plugin — M5

M5 adds a compiled Alhambra plugin example for the Cart, Checkout and Order
vertical slice. It follows the Catalog example but keeps all commerce domain
services host-owned.

## Contributions

The plugin registers three host views and navigation entries:

- Cart: reads the active cart and supports line quantity updates/removal.
- Checkout: creates a checkout draft, requires a deliberate payment
  authorization action, obtains a fulfillment quote, then submits an order.
- Orders: reads recent order summaries.

## Injected ports

- `CommerceCartPort`
- `CommerceCheckoutPort`
- `CommercePaymentPort`
- `CommerceFulfillmentPort`
- `CommerceOrderPort`

The contracts exchange stable identifiers and display projections. They do
not define Product, Customer, Money, PaymentMethod, Inventory or Order
persistence aggregates.

## Transaction and authorization boundaries

The host adapters must derive principal and tenant/workspace scope from trusted
host authentication context and authorize every read and command. No plugin
view accepts tenant IDs or credentials.

Payment authorization is a separate explicit user action; draft creation
never triggers it. Order submission requires both the payment authorization
reference and fulfillment quote reference. The owning backend must verify that
both belong to the same current checkout and trusted scope, check quote expiry,
and enforce idempotent submission keyed by the stable checkout operation.

Pricing owns all monetary calculation. The plugin receives formatted labels.
Supply Chain/Fulfillment owns availability, quoting and execution. Identity and
Customer own customer records. This package is not a backend implementation.

## Migration status

M5 is an independently testable plugin example and contract boundary. It does
not replace legacy Riverpod providers or routes, and it does not wire directly
to current legacy providers. Production host adapters and route migration are
the next step after tenant-scoped Cart/Checkout/Order services are available.

## Validation

The `Commerce Ordering Plugin` GitHub Actions workflow resolves dependencies,
runs Flutter analysis and tests for this package, and runs shared Plugin API
contract tests.
