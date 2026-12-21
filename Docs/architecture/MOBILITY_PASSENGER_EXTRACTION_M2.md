# Mobility / Ride capability extraction — M2

## Objective

Extract the first independently reusable Mobility capability from Passenger while keeping the app as a host and preserving its existing import surface.

## Source and owner audit

Inspected the moved Passenger host's ride-related models, providers, repository and tests, plus the shared Identity package and Finance `ky_money` package.

| Concern | M2 decision | Reason |
|---|---|---|
| `RideStatus` lifecycle enum | Move to Ride package | Shared ride lifecycle vocabulary; no UI dependency |
| Cancellation reason/initiator and payload | Move to Ride package | Stable locale-neutral contract already tested by Passenger |
| Lifecycle transition policy | Add to Ride package | Reusable domain invariant, independent of dispatch execution |
| `RideMatchState` with DriverModel and progress | Keep in Passenger host | Combines Ride, Dispatch and presentation progress |
| `RideMatchRepository` and in-memory simulator | Keep in Passenger host | Current implementation simulates matching/driver assignment; Dispatch boundary is not yet proven |
| BookingRequest / BookingMode | Keep in Passenger host | Contains promo, payment, corporate, rental, airport and intercity product concerns |
| FareBreakdown / RideOptionModel | Keep in Passenger host for now | Uses floating-point display estimates; Fare and exact-money ownership need a separate audit |
| TripRecord / TripStop | Keep in Passenger host for now | Presentation-oriented, mixed with place and fare display data |
| DriverModel | Keep in Passenger host | Driver identity/profile and Dispatch ownership need separate review |
| Wallet and payment methods | Exclude | Wallet remains Finance; payment is distinct from wallet ledger |

The repository contains `packages/alhambra_identity` for identity/organization concerns and `modules/finance/ky_money` for exact money. M2 does not duplicate either owner. It does not introduce a Driver, Dispatch, Fare, Location, Payment or Wallet package.

## Implementation

- Add pure-Dart `modules/mobility/ride` package named `alhambra_mobility_ride`.
- Export stable `RideStatus`, cancellation reason/initiator and `RideCancellation` contracts.
- Add immutable `RideLifecycle` with explicit forward transition rules and terminal-state protection.
- Keep UI labels in Passenger; no Flutter/Riverpod, network, persistence, maps or platform dependencies in Ride.
- Add a local path dependency from Passenger to Ride.
- Preserve Passenger import compatibility by re-exporting Ride types from the previous model files.
- Keep the Passenger matching repository and progress state host-owned; use the new canonical lifecycle and cancellation types.
- Add package tests for lifecycle transitions and stable cancellation codes/payload keys.

## Compatibility

The existing Passenger enum names/order, cancellation codes, payload keys and UTC timestamp normalization are preserved. The old Passenger source files remain as compatibility facades/re-exports; downstream imports are not forced to migrate in this milestone.

No route, deep link, local persistence key, localization key or server endpoint is changed. The cancellation payload is not an authoritative audit record: trusted backend services must supply authoritative identity, tenant scope, authorization, IDs and server timestamps.

## Non-goals

- No claim that the in-memory matching simulator is production dispatch.
- No speculative HTTP endpoint or transport adapter.
- No Fare conversion to exact money in this milestone.
- No wallet, payment method, payment attempt or ledger changes.
- No plugin registration or plugin runtime coupling.

## Verification

- Added pure-Dart package tests and retained existing Passenger cancellation tests.
- Passenger dependency resolution, analyzer, tests and mobile build are delegated to GitHub Actions.
- The repository's package architecture workflow discovers `pubspec.yaml` manifests and checks path dependencies/import boundaries.
- Do not mark M2 complete until package architecture and Passenger host CI pass. No local Dart/Flutter SDK execution is claimed.
