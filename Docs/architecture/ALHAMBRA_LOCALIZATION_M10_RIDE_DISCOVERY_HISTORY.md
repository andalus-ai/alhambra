# Passenger localization M10 — ride discovery and history

## Scope

Expand Passenger-owned English and Indonesian catalogs for the ride discovery and ride history presentation surfaces. This milestone adds catalog contracts only; it does not claim that the corresponding screens or nested widgets have been migrated to generated getters.

## Screen audit

The source audit identified user-facing literals in:

- `ride_discovery_screen.dart`: screen title, available-rides section, fare-details action, booking action and fare disclaimer.
- `ride_history_screen.dart`: screen title, tabs, search hint, export feedback, empty state and repeat/rating actions.

The fare disclaimer and booking action include a ride-type placeholder. They use a typed ICU placeholder so translations can reorder the value without string concatenation.

## Catalog changes

- Add 15 matching messages to `passenger_en.arb` and `passenger_id.arb`.
- Add descriptions for every new message.
- Define the `rideType` placeholder as a String in both catalogs for dynamic messages.
- Preserve the existing English-template key parity and locale-tag validation.

## Migration boundary

The generated localization API is produced by Flutter `gen-l10n`; it must not be hand-edited. Screen/widget call-site migration is deliberately a follow-up step that must run code generation first and migrate a bounded surface at a time. Do not treat unused catalog entries as completed UI localization.

## Validation

Run from `modules/passenger`:

```sh
python3 -m unittest discover -s scripts -p 'test_validate_arb_catalogs.py' -v
python3 scripts/validate_arb_catalogs.py
flutter gen-l10n
flutter test test/localization_test.dart --reporter expanded
```

The repository workflow is the source of truth for Flutter validation. No local Flutter/Dart SDK result is claimed by this change.
