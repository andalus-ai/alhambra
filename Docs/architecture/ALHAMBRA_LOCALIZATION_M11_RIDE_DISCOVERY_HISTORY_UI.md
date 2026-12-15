# Passenger localization M11 — ride discovery and history UI migration

## Scope

Migrate the user-facing strings audited in M10 from inline English literals to the generated Passenger localization API for the ride discovery and ride history screens.

## Migrated surfaces

- Ride discovery: screen title, map pickup/drop-off marker labels, available-rides heading, fare-details action, booking action and fare disclaimer.
- Ride history: screen title, export feedback, tabs, search hint, empty-state title/subtitle, repeat action and rate fallback.
- Reusable `EmptyState` and `LocationSearchField` remain locale-agnostic. Their owning screen supplies localized values through their existing string parameters; no localization dependency is added to shared widgets.

## Catalog changes

Two map marker labels were added to both Passenger catalogs (`ridePickupLabel`, `rideDropoffLabel`). Together with M10, the catalogs now contain 69 message keys each. Dynamic ride type text continues to use typed ICU String placeholders.

## Generated API and CI

- Do not hand-edit `passenger_localizations.dart`; the workflow runs `flutter gen-l10n` before formatting, analysis and tests.
- The localization contract job now formats the two migrated screens in addition to the generated API and localization test.
- The localization test asserts Indonesian values and both dynamic ride-type messages.
- Existing full Passenger analyzer/test jobs remain enabled and unchanged.

## Validation boundary

The source changes are committed, and both ARB files were parsed and compared for key and placeholder parity through the repository API. Flutter generation, Dart formatting, analyzer and Flutter tests require GitHub Actions; no local Flutter/Dart result is claimed.
