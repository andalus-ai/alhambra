# Mobility capability family

`modules/mobility/` groups reusable mobility capabilities and mobility product hosts. It is an organizational family, not a monolithic package, runtime or mandatory dependency.

## Current structure

| Path | Role | Status |
|---|---|---|
| `passenger_app/` | Runnable Passenger Flutter host and presentation | Existing application host |
| `ride/` | Ride lifecycle and cancellation capability | Implemented pure-Dart package: `alhambra_mobility_ride` |
| `dispatch/` | Matching and assignment capability | Future extraction; current Passenger simulator remains host/demo-owned |
| `fare/` | Fare quote and pricing contracts | Planned; keep pricing policy distinct from display |
| `driver/`, `vehicle/` | Mobility-specific driver/vehicle operational capabilities | Planned; reuse shared identity/profile where appropriate |
| `location/`, `navigation/` | Neutral place/location contracts and optional map/routing adapters | Planned; SDKs remain optional adapters |

Do not create empty placeholder packages for planned rows. A capability package is introduced only when it has a coherent owner, stable public API, independent consumer and tests.

## Ownership and reuse

- **Ride** owns ride lifecycle states, forward transition policy and cancellation contracts.
- **Dispatch** owns matching and assignment workflows. Passenger's current in-memory simulator is not a production dispatch service.
- **Fare** owns reusable quote/breakdown/expiry contracts when independently consumed.
- **Driver/Vehicle** own only mobility-specific operational facts. Identity and person/company profile remain with shared identity/profile capabilities.
- **Location** owns neutral coordinates/place references. Google Maps, Geolocator and routing providers are optional adapters.
- **Passenger** is a host/presentation consumer; it must not become the dependency of reusable domain packages.
- **Wallet/stored value belongs to `modules/finance/`**, not Mobility. Reuse Finance's `ky_money`; wallet balances and ledger facts must not be duplicated in Ride.
- **Payment is separate from Wallet**. Payment method selection, payment attempts and provider execution are distinct contracts; provider SDKs stay in optional host adapters.
- Reuse existing Commerce, Finance, Security, Survey and shared packages after inspecting their public APIs. Do not duplicate promotions, accounting, feedback, identity, support or notifications inside Mobility.

## Package naming and layout

- Use the family prefix `alhambra_mobility_*` for new independently reusable Alhambra capability packages, following the repository's capability package naming conventions.
- Keep legacy `ky_*` packages and app names stable until consumers, serialized formats and compatibility migrations have been audited.
- Prefer one package per independently selectable capability. Do not split every screen, model or provider into its own package.
- Keep domain/application contracts Flutter-independent. Flutter/Riverpod UI, routing, persistence, networking and platform/provider SDKs belong in presentation or optional adapters.
- Keep dependencies acyclic; cross-capability coordination is composed by the host through narrow ports/events, not peer imports.

## Migration

The former `modules/passenger/` app now lives at `modules/mobility/passenger_app/`. The Ride lifecycle/cancellation contract is extracted into `ride/`; Passenger retains compatibility facades and the demo matching adapter.

See:
- [M0 ownership and source inventory](../../Docs/architecture/MOBILITY_PASSENGER_EXTRACTION_M0.md)
- [M1 family grouping and Passenger host relocation](../../Docs/architecture/MOBILITY_PASSENGER_EXTRACTION_M1.md)
- [M2 Ride capability extraction](../../Docs/architecture/MOBILITY_PASSENGER_EXTRACTION_M2.md)
- [M3 Finance Wallet contracts and migration boundary](../../Docs/architecture/MOBILITY_PASSENGER_EXTRACTION_M3.md)
- [M4 versioned wallet and payment-method storage migration](../../Docs/architecture/MOBILITY_PASSENGER_EXTRACTION_M4.md)
