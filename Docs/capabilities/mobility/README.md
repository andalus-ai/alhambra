# Mobility capability family

`modules/mobility/` is the intended organizational family for reusable mobility capabilities. It is not one mandatory package, application, runtime or plugin. Products compose only the capabilities they need.

## Ownership

- **Ride** owns ride requests, booking lifecycle, cancellation and ride-specific trip state.
- **Dispatch** owns matching and assignment workflows.
- **Fare/Pricing** owns reusable quote and fare contracts where independent consumers justify the boundary.
- **Driver** and **Vehicle** own mobility-specific operational facts not already owned by shared identity/profile capabilities.
- **Location** owns neutral location/place contracts; Maps and Navigation SDKs remain optional adapters.
- **Passenger** is a presentation/host consumer, not the owner of these domains.
- **Wallet** belongs to the Finance family, not Mobility. It builds on the existing `ky_money` owner.
- **Payment** is separate from Wallet; payment-provider execution belongs in optional adapters/host composition.

Do not create packages for every screen or split Trip from Ride until a second consumer demonstrates that the lifecycle semantics are genuinely shared.

## Dependency rules

- Flutter-independent domain contracts; no Passenger, Riverpod, GoRouter, Firebase, Google Maps, Geolocator, Stripe or persistence SDK dependencies.
- Host-injected ports, immutable DTOs, stable IDs and versioned serialization.
- Acyclic dependencies and one canonical owner per domain.
- Reuse existing identity, money, plugin, localization and host infrastructure.
- Keep demo/in-memory implementations clearly distinct from production adapters.

## Repository location

- [Mobility module family under modules/](../../modules/mobility/README.md)
- [Passenger host application](../../modules/mobility/passenger_app/README.md)

## Extraction status

- [M0 Passenger/Mobility extraction audit](../../architecture/MOBILITY_PASSENGER_EXTRACTION_M0.md)
