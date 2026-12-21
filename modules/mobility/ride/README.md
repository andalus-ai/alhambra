# Alhambra Mobility Ride

A pure-Dart capability package for ride lifecycle and cancellation contracts.
It has no Flutter, Riverpod, routing, networking, persistence, map SDK, driver
profile, fare calculation, wallet or payment dependency.

## Scope

- Stable ride lifecycle states used by the Passenger host.
- Forward lifecycle transition policy.
- Locale-neutral cancellation reason/initiator codes and compatibility event
  payload.
- Immutable lifecycle value object for application services and adapters.

## Deliberate boundaries

- Matching/driver assignment execution belongs to a future Dispatch capability.
  This package does not find, rank or assign drivers.
- Driver and vehicle profile data are not Ride-owned.
- Fare quotes and exact money are not owned here. Reuse Finance's
  `modules/finance/ky_money` when a fare/payment contract is designed.
- Booking options that contain promo, payment, corporate project, rental,
  airport and intercity product policy remain host-owned pending separate
  consumer and owner audits.
- Persistence, tenant scope, authenticated actor identity, authorization,
  transport and event delivery are injected by the host/backend.
- The current Passenger in-memory matching simulator remains a demo adapter;
  this package does not make it production-ready.

## Compatibility

The `RideStatus` enum identifiers/order, cancellation enum identifiers,
stable cancellation codes and `toEventPayload()` keys are retained from the
Passenger implementation. The Passenger model files re-export these types so
existing imports continue to compile after adding the local package dependency.

The payload's timestamp is normalized to UTC. It is not a durable audit event;
trusted backend services must assign authoritative IDs, actor/tenant context
and server time.

## Use

```dart
import 'package:alhambra_mobility_ride/alhambra_mobility_ride.dart';

final lifecycle = RideLifecycle(status: RideStatus.searching)
    .transitionTo(RideStatus.driverAssigned);
```

## Verification

Run `dart analyze` and `dart test` from this package. Passenger integration
must also run the host analyzer, tests and mobile build in CI.
