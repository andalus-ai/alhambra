# Passenger / Payment extraction — M9

## Objective

Define and harden the trusted host/backend boundary required before any Alhambra product enables live payment processing.

## Reuse and ownership

- Reused Payment Core's existing PaymentRequest, PaymentAttempt, PaymentInstrument, PaymentGateway and lifecycle contracts.
- Reused the Stripe Flutter adapter's existing StripePaymentBackend host port; no competing backend package or duplicate payment model was introduced.
- Finance remains the owner of wallet balances and ledger postings.
- Product identity/security and trusted backend infrastructure remain host-owned.

## Implemented

- Added runtime validation in StripePaymentGateway for:
  - non-empty attempt identifiers;
  - returned attempt idempotency key matching the submitted PaymentRequest;
  - returned instrument identity matching the requested PaymentInstrument;
  - non-empty ephemeral PaymentSheet client secret and merchant display name;
  - fetch/cancel responses matching the requested attempt identifier.
- Added adapter tests for idempotency mismatch, attempt identifier mismatch and blank client secret.
- Added the provider-neutral host/backend contract at modules/payment/docs/HOST_BACKEND_CONTRACT_M9.md.
- Documented trusted tenant/actor authorization, request identity, provider token boundaries, webhook verification/deduplication, durable state reconciliation, Finance settlement deduplication and production acceptance evidence.
- Updated Payment and Stripe adapter contributor guidance and READMEs.

## Explicit non-goals

- No HTTP route or wire format is prescribed.
- No production backend, database schema, webhook receiver, Stripe secret, merchant onboarding or provider credential is added.
- No Finance posting adapter or automatic wallet credit is implemented.
- No production readiness, PCI compliance or durable server-side idempotency is claimed.

## Validation

- Added adapter tests for the new contract checks.
- The existing payment-stripe-adapter workflow is the CI validation path.
- Report actual GitHub Actions outcomes separately. No local Flutter/Dart SDK execution is implied.

## Next decision

Select the real product/service that owns payment processing and inspect its trusted identity, tenant isolation, transaction manager, persistence, outbox and Finance posting capabilities before implementing a concrete backend adapter. If no suitable authoritative host exists, keep the contract port-only.
