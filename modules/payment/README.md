# Payment capability family

Payment is an optional, provider-neutral capability. It owns payment instruments, payment attempts, provider gateway contracts and payment lifecycle policy. It does not own wallet balances or accounting ledger entries.

## Packages

- [Core](core/README.md) — pure Dart saved-method contracts/repository ports, payment instrument and attempt contracts, and lifecycle rules.
- [UI](ui/README.md) — optional Flutter atomic and composite presentation components.
- [Stripe Flutter adapter](adapters/stripe_flutter/README.md) — optional provider integration implementing the core gateway port.

Provider SDKs, credentials, tokenization, durable persistence, trusted tenant/actor scope, authorization, idempotency enforcement and settlement execution belong to host-injected adapters and trusted backends. Finance remains the owner of Money and wallet/ledger records.

See [Host/backend integration contract M9](docs/HOST_BACKEND_CONTRACT_M9.md), [Payment extraction M5](../../Docs/architecture/MOBILITY_PASSENGER_EXTRACTION_M5.md), [Passenger integration M6](../../Docs/architecture/MOBILITY_PASSENGER_EXTRACTION_M6.md), [Stripe adapter M7](../../Docs/architecture/MOBILITY_PASSENGER_EXTRACTION_M7.md), and [Payment UI composition M8](../../Docs/architecture/MOBILITY_PASSENGER_EXTRACTION_M8.md).
