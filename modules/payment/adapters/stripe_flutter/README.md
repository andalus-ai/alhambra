# Alhambra Stripe Flutter adapter

Optional Stripe PaymentSheet adapter for alhambra_payment_core.

## Composition

- StripePaymentGateway implements the provider-neutral PaymentGateway port.
- StripePaymentBackend is implemented by the host against its trusted backend.
- FlutterStripePaymentSheetPresenter is the optional flutter_stripe presentation adapter.
- The adapter creates a server-side session, presents the client secret, then fetches the authoritative attempt state from the backend. Dismissing PaymentSheet is not treated as cancelling a PaymentIntent.
- The gateway rejects backend responses whose attempt identity or idempotency identity does not match the original command, and rejects missing ephemeral presentation material before opening PaymentSheet.

## Security boundary

The Flutter app must never hold Stripe secret keys. The backend must authenticate the actor, derive tenant scope from trusted identity, enforce idempotency, create/confirm/cancel intents as appropriate, verify Stripe webhooks and return authoritative attempt state. Client secrets are ephemeral and must not be persisted or logged.

This package does not provide a backend implementation, merchant onboarding, publishable-key configuration, webhook processing, durable persistence or production readiness by itself. A host must configure Stripe's publishable key and inject a real StripePaymentBackend.

See [Payment host/backend integration contract M9](../../docs/HOST_BACKEND_CONTRACT_M9.md) for the provider-neutral acceptance gate and Finance settlement boundary.

## Verification

From this directory run flutter pub get, dart format --output=none --set-exit-if-changed lib test, flutter analyze and flutter test.
