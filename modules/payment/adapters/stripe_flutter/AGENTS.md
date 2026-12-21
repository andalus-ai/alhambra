# Stripe Flutter adapter contributor guidance

These rules supplement modules/AGENTS.md and modules/payment/AGENTS.md.

- This is an optional infrastructure adapter, never a dependency of Payment Core or Alhambra foundation.
- Implement the public Payment Core PaymentGateway port; do not duplicate payment models, Money, status enums or lifecycle policy.
- Inject a trusted backend port. Never embed Stripe secret keys, backend URLs, tenant identifiers or credentials in this package.
- Treat PaymentSheet success/dismissal as a UI result only. Refresh the attempt from the backend and never infer capture, refund, cancellation or settlement from the sheet result.
- Validate backend response identity against the original command: idempotency key and instrument ID must match the created attempt; fetch/cancel must return the requested attempt ID; ephemeral client secret and merchant display name must be non-empty before presenting the sheet.
- Backend implementations must own authorization, trusted actor/tenant scope, idempotency, PaymentIntent creation/cancellation, webhook verification and durable state.
- Keep ephemeral client secrets in memory only; never persist, log, send to analytics or expose them through UI read models.
- Keep Flutter/Stripe SDK calls behind StripePaymentSheetPresenter so gateway behavior is testable without platform channels.
- Do not introduce a default backend implementation or claim production readiness without a verified server contract and integration evidence.
- Follow modules/payment/docs/HOST_BACKEND_CONTRACT_M9.md for idempotency, webhook, settlement, reconciliation and backend acceptance requirements.
