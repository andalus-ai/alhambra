# Payment capability contributor guidance

These rules supplement modules/AGENTS.md.

- Payment is optional and provider-neutral. Do not make it a mandatory dependency of Alhambra foundations, Finance Wallet, Ride or Passenger.
- **Numou is the default backend/service integration for Andalus products.** Keep the Numou integration adapter as the default composition path; allow alternative hosts through explicit configuration or injected ports, not by making Numou support an afterthought.
- Keep Alhambra's Payment contracts transport-neutral. Do not import Numou Java classes, Quarkus, REST clients or server SDKs into Payment Core or UI.
- Payment owns safe saved-method metadata and its repository port, instrument metadata, payment-attempt contracts, lifecycle policy and gateway ports. Finance owns wallet balances, stored value and posted ledger movements.
- Keep core/ pure Dart: no Flutter, Riverpod, UI, provider SDK, HTTP client, storage plugin, app routing or global service locator.
- Keep ui/ an optional Flutter presentation package. It may depend on Payment Core and shared neutral UI primitives, never the reverse.
- Keep provider SDKs and network/persistence implementations in optional adapter packages under adapters/; host/backend implementations remain injected and optional. Never ship secret keys or collect/store raw PAN, CVV or other sensitive payment credentials in UI/domain models.
- Instrument references are opaque provider/backend references, not authorization. A trusted backend must enforce owner/tenant scope, authorization, idempotency, provider webhook verification and durable state transitions.
- Payment attempts are not wallet transactions. Capture/refund settlement must integrate with Finance through explicit host/backend contracts; do not mutate Finance balances or ledger from Payment Core/UI.
- Follow the atomic → composite → domain-specific UI composition model in Docs/architecture/UI_COMPONENT_COMPOSITION_MODEL_M0.md. Keep atomic widgets single-purpose and compose domain-aware UI from them. Do not create a package per widget.
- Keep domain policy and state transitions out of widgets, callbacks, providers and view models. UI renders immutable values and emits caller-owned intents.
- Preserve unknown provider/status codes at integration boundaries; reject unsupported transitions rather than silently coercing state.
- Add pure-Dart tests for value validation, immutability and lifecycle transitions. Add widget tests for visible state, semantics, accessibility and responsive constraints.
- Do not claim production payment processing, PCI compliance, durable settlement or backend authorization from client-side contracts or demo adapters.
- Follow modules/payment/docs/HOST_BACKEND_CONTRACT_M9.md for host authorization, tenant/actor scope, idempotency identity, tokenization, webhook reconciliation and Finance settlement boundaries.
