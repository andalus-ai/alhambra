# Commerce Checkout Expiry Guard — M7

## Scope

M7 hardens the M5 Checkout presentation flow while the host-service
implementation gate from M6 remains open. It does not claim to deliver
production Cart, Payment, Fulfillment or Order adapters.

## Change

- Adds a deterministic `isFulfillmentQuoteUsable` contract helper.
- Disables Place Order when the quote is expired.
- Re-checks quote expiry inside the submit callback to close the gap between
  rendering the button and executing the action.
- Shows a clear prompt to request a fresh quote.
- Adds boundary tests for before-expiry, exactly-at-expiry and after-expiry.

## Security boundary

The client-side expiry guard is a usability and stale-state safeguard only.
It is not an authorization check and cannot be trusted as the final gate.
The host Order service must independently verify that the quote:
- belongs to the authenticated tenant/workspace and principal;
- belongs to the exact checkout being submitted;
- is still valid according to the service's authoritative clock;
- has not been consumed or invalidated.

The host must also validate payment authorization ownership/status and enforce
idempotent order submission. This plugin has no trusted host-service
implementation in this repository yet.

## Verification

The `Commerce Ordering Plugin` workflow runs Flutter analysis and tests for
this package and shared Plugin API tests. A green run is required before
considering this milestone complete.
