# Payment capability family

Payment is an optional, provider-neutral capability. It owns payment instruments, payment attempts, provider gateway contracts and payment lifecycle policy. It does not own wallet balances or accounting ledger entries.

**Default backend:** Numou services. Alhambra products should compose Payment through the Numou integration by default. Alternative backends remain possible through explicit host configuration and injected ports; they must not cause Numou dependencies to leak into Payment Core or UI.

## Packages

- [Core](core/README.md) — pure Dart saved-method metadata/repository ports, payment instrument and attempt contracts, and lifecycle rules.
- [UI](ui/README.md) — optional Flutter atomic and composite presentation components.
- [Stripe Flutter adapter](adapters/stripe_flutter/README.md) — optional provider integration implementing the core gateway port.
- Numou host integration — planned adapter boundary; it will consume Numou's versioned service contract without importing backend implementation details into Payment Core or UI.

Provider SDKs, credentials, tokenization, durable persistence, trusted tenant/actor scope, authorization, idempotency enforcement and settlement execution belong to trusted backend services. Finance remains the owner of Money and wallet/ledger records.

See [Host/backend integration contract M9](docs/HOST_BACKEND_CONTRACT_M9.md), [Numou service integration readiness M10](../../Docs/architecture/MOBILITY_PASSENGER_EXTRACTION_M10.md), [Payment extraction M5](../../Docs/architecture/MOBILITY_PASSENGER_EXTRACTION_M5.md), [Passenger integration M6](../../Docs/architecture/MOBILITY_PASSENGER_EXTRACTION_M6.md), [Stripe adapter M7](../../Docs/architecture/MOBILITY_PASSENGER_EXTRACTION_M7.md), and [Payment UI composition M8](../../Docs/architecture/MOBILITY_PASSENGER_EXTRACTION_M8.md).
