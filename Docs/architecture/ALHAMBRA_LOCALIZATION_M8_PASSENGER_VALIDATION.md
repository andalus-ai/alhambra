# Passenger localization validation M8

## Status

Focused CI contract introduced alongside the existing full Passenger app checks.

## Problem

The Passenger application has unrelated repository-wide analyzer and test failures caused by missing legacy app files, dependencies and symbols. The solution is not to suppress or downgrade full checks. Keep full Passenger analysis and tests visible, and add an independently useful localization contract job.

## Focused acceptance gate

The `passenger-localization-contract` job resolves dependencies, runs Flutter `gen-l10n`, validates ARB JSON and locale tags, enforces English-template key parity and non-empty translations, checks placeholder-name/type parity, checks generated API/test formatting, enforces retirement of the legacy localization facade, and runs the isolated generated-catalog test.

This is a focused contract, not a claim that the entire Passenger app builds or analyzes cleanly. Flutter code generation remains authoritative for ICU message syntax and generated API shape.

## Full-app checks remain separate

The existing Passenger job continues to run full `flutter analyze --fatal-infos` and the complete test suite. Failures remain visible until the underlying app baseline is repaired. Do not add `continue-on-error`, broad exclusions, or fake stubs to make the localization job green.

## Ownership and maintenance

- Passenger owns its ARB catalogs and validator under `modules/passenger/scripts`.
- Add locales only when the Passenger host ships their generated delegate.
- Update all shipped catalogs together and preserve placeholder contracts.
- Keep locale-neutral domain/provider/service APIs independent of presentation copy.
- Keep the focused test isolated from unrelated app providers; persistence and settings restoration tests remain in broader Passenger validation until their dependency graph can be cleanly isolated.

## Commands

From `modules/passenger`:

```sh
flutter pub get
flutter gen-l10n
python3 scripts/validate_arb_catalogs.py
python3 scripts/check_localization_usage.py
dart format --output=none --set-exit-if-changed lib/localization/passenger_localizations.dart test/localization_test.dart
flutter test test/localization_test.dart --reporter expanded
```

These focused commands complement, but do not replace, full app analysis, tests, platform builds or device integration tests.
