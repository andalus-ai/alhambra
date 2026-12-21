# Passenger / Payment extraction — M6

## Objective

Move saved payment-method domain contracts out of Passenger, give Payment Core ownership of the repository port, and separate Passenger's local method adapter from its wallet repository.

## Implemented

- Added pure-Dart `PaymentMethod` and `PaymentMethodType` contracts to `alhambra_payment_core`.
- Preserved the legacy JSON fields and enum values for existing Passenger data.
- Unknown persisted method types now fail explicitly instead of silently becoming a card.
- Added the pure-Dart `PaymentMethodRepository` port.
- Passenger's `wallet_model.dart` retains a compatibility export but no longer owns payment-method model definitions.
- Added `PassengerLocalPaymentMethodRepository` as a host adapter, using the legacy key for reads and the versioned `passenger_payment_methods_v1` key for writes. The old `wallet_payment_methods` key remains untouched as a rollback copy.
- Removed payment-method persistence operations and state from `WalletRepository`; wallet storage now concerns only the local demo wallet.
- Passenger provider composition now injects the Payment Core repository port.
- Added core and Passenger adapter tests.

## Ownership

- Payment Core owns safe payment-method metadata and the repository contract.
- Passenger owns the local persistence adapter, UI state and composition.
- Finance owns wallet balances and ledger movements; Passenger's current local wallet remains demo-only.
- Payment Core and local preferences do not tokenize cards, authorize payments or hold payment credentials.

## Security and compatibility limitations

- The current Add Card screen is still a demo enrollment form. The Passenger notifier reduces the entered number to last-four display metadata before saving; no full number or CVV is persisted or passed to a provider.
- This is not provider tokenization, PCI certification, a secure card vault or a production payment method enrollment flow.
- Existing Stripe integration remains an unconfigured client-side demo/stub. It is not a production adapter and remains unchanged in this milestone.
- Existing storage key is preserved for reads and rollback; writes go to the versioned key. No destructive cleanup is performed.
- No wallet balance or ledger behavior is migrated into Payment.

## Validation

- Core tests cover JSON compatibility, known type round-trips and rejection of unknown/malformed values.
- Passenger tests cover seed data, versioned writes, removal and malformed legacy data.
- The existing Mobility workflow runs Passenger Flutter analyze, tests and Android debug build. Report actual CI outcomes separately; no local SDK execution is implied.
