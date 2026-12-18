# Passenger ride cancellation lifecycle M16

## Scope

Introduce a structured passenger cancellation flow for the current ride-monitoring demo. The UI collects a reason and confirms intent before the repository transitions the ride to `cancelled`.

## Domain contract

- `RideCancellationReason` contains stable reason codes: changed plans, driver delay, incorrect pickup, high fare, mistaken booking and other.
- `RideCancellationInitiator` distinguishes passenger, driver and system actors. This milestone wires the passenger initiator only; driver/system cancellation adapters remain future integration work.
- `RideCancellation` carries the reason, initiator and UTC request timestamp. Event payloads contain locale-neutral codes and an ISO-8601 UTC timestamp.
- The in-memory repository stores the cancellation on `RideMatchState` and prevents a second cancellation or cancellation after arrival.

## Presentation and localization

- Passenger sees a localized reason sheet and must select a reason before confirming.
- English and Indonesian catalogs own the labels. Domain/provider/repository state never stores translated text.
- The ride-monitoring action calls the typed notifier method, surfaces a demo confirmation, and renders a terminal cancelled state rather than continuing to show an in-progress trip.

## Explicit limitations

- The repository remains in-memory. The cancellation object is not a durable audit record and does not provide server idempotency, authoritative actor identity, or reconciliation.
- No cancellation-fee policy or pricing quote exists in the current code. The UI does not invent a fee, promise a waiver, or claim a fee amount. A later backend contract must return applicable fee details before confirmation when required.
- The current action is passenger-originated. Driver/system reasons and server-side authorization are not implemented here.

## Validation

Run Passenger `flutter gen-l10n`, ARB parity/placeholder validation, focused formatting, cancellation model/repository tests, localization contract tests, full analysis and Passenger test suite. GitHub Actions is the source of truth for Flutter validation; no local Flutter/Dart SDK is available in this environment.
