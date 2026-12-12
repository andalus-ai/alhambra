# Commerce Ordering Plugin

A compiled Alhambra plugin example that contributes Cart, Checkout and Order
views through the host Plugin API.

## Composition

The host constructs the plugin with implementations of:

- `CommerceCartPort` — tenant-scoped cart read and line mutations.
- `CommerceCheckoutPort` — create a checkout draft and submit an order.
- `CommercePaymentPort` — authorize a selected payment option.
- `CommerceFulfillmentPort` — obtain an eligible fulfillment quote.
- `CommerceOrderPort` — query recent order summaries.

All adapters are host-owned. They must derive tenant/workspace and principal
scope from trusted host authentication state, enforce authorization on every
operation, and never accept caller-supplied tenant IDs or credentials from the
plugin UI.

## Ownership boundaries

- Product owns product identity and product master data.
- Cart owns the commercial cart and line lifecycle.
- Checkout orchestrates a draft using Payment and Fulfillment ports.
- Payment owns payment authorization/execution; this plugin does not collect
  credentials or call payment providers directly.
- Fulfillment/Supply Chain owns fulfillment eligibility and execution.
- Order owns order persistence and lifecycle.
- Pricing owns price calculation. The plugin displays host-formatted labels
  and intentionally does not define a Money type.
- Customer/Identity owns customer identity and profile data.

The plugin does not import the legacy Commerce Riverpod providers, POS models,
`ky_core`, Product persistence models or backend clients.

## Checkout safety

Payment authorization is a separate, explicit user action. The UI does not
authorize payment while loading a checkout draft. Order submission requires
both a payment authorization reference and a fulfillment quote reference.
The host must validate that both references belong to the same checkout,
principal, tenant/workspace and current unexpired draft before placing the
order. Submission must be idempotent for a stable checkout/request key.

## Limitations

This is a host-composable UI and contract example, not a production backend.
It does not provide persistence, pricing, tax, discount, inventory reservation,
payment processing, fulfillment dispatch, customer master data or tenant
authorization. Those guarantees belong to owning services and host adapters.

## Validation

Run:

```sh
flutter pub get
flutter analyze --fatal-infos
flutter test --reporter expanded
```
