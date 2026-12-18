# Commerce Ordering Host Integration — M6

## Outcome

M6 audited the legacy Cart/Checkout/Order implementation before connecting the
M5 plugin ports. The audit confirms that the current legacy providers are not
production host-service adapters and must not be wired directly into the plugin.

## Findings

| Area | Verified implementation | Migration consequence |
|---|---|---|
| Cart | `cartProvider` is a process-local Riverpod `StateNotifier` containing a list of legacy `CartItem` values. | No durable, tenant-scoped host Cart service is present at this seam. |
| Checkout | `CheckoutSessionNotifier.complete` validates a session, creates an order through `ecommerceOrdersProvider`, clears the cart and resets the session. It imports POS channel/customer/order types. | This is legacy UI orchestration, not the M5 host checkout/payment/fulfillment port implementation. |
| Checkout duplicate | `checkout_provider.dart` and `ecommerce_checkout_provider.dart` contained identical provider implementations. | Keep `checkout_provider.dart` canonical and retain the old path as a deprecated forwarding export. |
| Order | `ecommerceOrdersProvider` is an in-memory `StateNotifier<List<pos_order.Order>>`; it builds POS orders through `buildPOSOrder`. | It is not durable order persistence, tenant-scoped querying, or an idempotent order-submission service. |

## Changes in M6

- Consolidated the duplicate Checkout implementation without breaking the
  legacy `ecommerce_checkout_provider.dart` import path.
- Preserved the current legacy Cart, Checkout and Order behavior; no routes,
  providers or domain models were deleted.
- Recorded the concrete host-service prerequisites below rather than
  fabricating adapters over process-local state.

## Required host capabilities before route migration

The application composition root must supply real implementations for:

1. Cart read/update/remove with trusted tenant/workspace and principal context.
2. Checkout draft creation and validation against authoritative pricing.
3. Payment authorization through the owning Payment capability, with an
   explicit user action and scoped authorization reference.
4. Fulfillment quoting through the owning Supply Chain/Fulfillment capability,
   including quote expiry and checkout association.
5. Durable Order submission and recent-order reads, with idempotency,
   authorization, and audit behavior.

Tenant/workspace identifiers must be derived from trusted host authentication
context, never accepted from plugin UI input. The host must verify that payment
and fulfillment references belong to the same checkout and scope before order
submission.

## Migration gate

**Legacy Cart/Checkout/Order route migration remains blocked** until the host
composition root exposes these services and integration tests prove tenant
isolation, authorization, quote expiry, payment-reference validation,
idempotent submission/replay, and compatibility with existing deep links.

M7 should implement the host adapter composition against real service owners;
it should not wrap the in-memory Riverpod providers and describe them as
production services.
