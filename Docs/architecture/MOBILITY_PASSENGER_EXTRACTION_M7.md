# Passenger / Payment extraction — M7

## Objective

Extract Stripe PaymentSheet integration from Passenger-specific implementation into an optional adapter that implements Payment Core's provider-neutral gateway contract.

## Implemented

- Added optional `alhambra_payment_stripe_flutter` package under `modules/payment/adapters/stripe_flutter`.
- Added `StripePaymentBackend` host port for server-created sessions, authoritative attempt reads and backend cancellation.
- Added `StripePaymentSheetPresenter` abstraction and default `FlutterStripePaymentSheetPresenter` backed by `flutter_stripe`.
- Added `StripePaymentGateway` implementing Payment Core's `PaymentGateway`.
- PaymentSheet success or dismissal always triggers an authoritative backend attempt refresh. Dismissing the sheet does not cancel the PaymentIntent.
- Added adapter tests with fake backend/presenter, requiring no platform channels.
- Added package guidance and dedicated CI.

## Security and ownership

- Stripe secret keys remain server-side. The Flutter package receives only an ephemeral PaymentIntent client secret.
- The host must implement authenticated backend calls, trusted tenant/actor scope, idempotency, durable state, webhook verification and server-side provider credentials.
- Client UI state is never treated as proof of capture, refund, cancellation or settlement.
- Payment Core remains provider-neutral and does not depend on Stripe.
- This package is optional and is not a backend implementation.

## Compatibility

- Passenger's existing unconfigured Stripe demo repository remains unchanged in this milestone. Host migration to the new adapter is a separate composition step once a real backend contract and configuration are available.
- No production payment processing or PCI compliance is claimed.

## Validation

- Tests cover backend-authoritative state after successful presentation, dismissed PaymentSheet behavior and backend cancellation.
- The adapter workflow runs Flutter dependency resolution, formatting, analysis and tests. Report actual CI outcomes separately.
