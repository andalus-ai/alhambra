# Passenger / Payment extraction — M5

## Objective

Establish Payment as an optional, provider-neutral capability and enforce a clean separation between domain logic and Flutter presentation.

## Ownership

- Payment Core owns payment instrument metadata, payment-attempt contracts, lifecycle transition policy and the host-injected gateway port.
- Payment UI owns optional Flutter presentation only.
- Finance owns canonical Money, wallet accounts, balances and posted ledger movements.
- Provider SDKs, tokenization, network calls, persistence, trusted actor/tenant scope, authorization, idempotency enforcement, webhook verification and settlement execution remain host/backend adapter responsibilities.
- Mobility/Ride and Passenger consume Payment through host composition. Payment does not depend on Passenger, Ride or Finance Wallet.

## Implemented

- Added pure-Dart `alhambra_payment_core` with exact `ky_money` amounts, immutable instrument/attempt snapshots, a provider-neutral request/gateway contract and explicit lifecycle transition policy.
- Added optional Flutter `alhambra_payment_ui` with atomic `PaymentStatusMark` and composite `PaymentInstrumentTile`.
- Added package-local contributor rules and family-level ownership documentation.
- Updated the module guidance to require atomic/composite component composition and strict core/UI dependency direction.

## Deliberate non-goals

- No live Passenger repository/provider/UI switch in this milestone. Existing Passenger `PaymentMethod` and Stripe demo adapter remain compatibility-host code until a separately tested migration.
- No production Stripe/Midtrans adapter, secret management, card tokenization, backend endpoint, persistence implementation, authorization, durable idempotency, settlement or Finance posting.
- No wallet ledger or Money duplicate.
- UI package is optional and is not a mandatory dependency of Payment Core or Alhambra foundation.

## Validation

- Core tests cover valid authorization/capture progression, invalid transitions, terminal-state protection and partial refund progression.
- Flutter UI components are intentionally small and presentation-only; add widget tests before broad host adoption.
- CI runs package-specific Dart/Flutter checks. Report actual workflow results separately; local SDK execution is not implied.
