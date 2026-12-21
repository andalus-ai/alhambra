# Passenger / Payment extraction — M8

## Objective

Compose the optional Payment UI in Passenger, keep domain/UI responsibilities separated, and retire the misleading in-app Stripe stub.

## Implemented

- Added atomic `PaymentMethodTypeIcon` to render one saved-method category.
- Added composite `PaymentMethodTile`, composing the atomic category icon with method metadata, a host-supplied default label and caller-owned interaction.
- Exported both components from `alhambra_payment_ui` and added widget tests.
- Passenger explicitly selects `alhambra_payment_ui` and renders saved methods through `PaymentMethodTile`.
- Removed Passenger's local `_iconFor` mapping and direct `flutter_stripe` dependency.
- Removed the old `PaymentGatewayRepository` / `StripePaymentGatewayRepository` stub and its misleading PaymentSheet checkout button.
- Stripe integration remains available only through the optional `alhambra_payment_stripe_flutter` adapter and a host-injected trusted backend.

## Ownership

- Payment Core owns saved-method models, gateway/repository ports and lifecycle policy.
- Payment UI owns atomic/composite rendering only. It does not fetch, mutate or authorize.
- Passenger owns screen composition, localized labels, state orchestration and local demo storage adapter.
- Optional Stripe adapter owns SDK presentation and delegates authoritative payment state to a host backend.
- Finance remains the owner of wallet balances and ledger movements.

## Deliberate limitations

- Passenger's current top-up controls remain local demo behavior; they do not create a PaymentAttempt, capture money or post to Finance.
- Saved methods are display metadata only, not tokenized payment instruments. The last-four demo form is not a card enrollment/tokenization flow.
- Passenger no longer ships Stripe SDK as a direct dependency and no longer advertises a fake/unfinished card checkout flow.
- A product host may add the optional Stripe adapter only after it supplies a real backend implementation, trusted identity/tenant scope, idempotency, webhook verification and a tokenized PaymentInstrument.

## Validation

- Payment UI tests cover atomic icon rendering, composite metadata, host-provided labels, semantics and caller-owned interaction.
- Passenger CI covers dependency resolution, analysis, tests and Android debug build.
- Report actual workflow results separately; no local Flutter SDK execution is implied.
