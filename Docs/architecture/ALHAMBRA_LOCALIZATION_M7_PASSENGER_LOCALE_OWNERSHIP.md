# Passenger locale ownership and compatibility retirement — M7

**Status:** implementation in draft PR  
**Scope:** retire Passenger's temporary translation facade and make the persisted settings value the single source of truth for the module host locale.

## Ownership

- Passenger's standalone host owns locale application and reads the normalized `AppSettings.language` preference.
- `MaterialApp.router.locale` is derived directly from that setting using the shared `LocaleTag` contract.
- The settings screen writes only supported locale codes; it no longer coordinates a separate Riverpod locale state.
- Static translations remain in Passenger-owned ARB catalogs and are accessed through `PassengerLocalizations.of(context)`.
- `app_strings.dart`, `locale_provider.dart`, `AppLocale` and `WidgetRef.tr(key)` are removed. The CI guard rejects their reintroduction or imports.

## Restore ordering and persistence

Settings restore is asynchronous. A user can change a setting before the stored record has finished loading. Previously, the late restore replaced the entire state and could overwrite the user's change.

The notifier now tracks locally edited fields and merges the restored record field-by-field:
- locally edited fields keep the user's current value;
- untouched fields receive the persisted value;
- writes are deferred until restore completes, preventing an early write from replacing the stored record before it has been read;
- legacy `Bahasa Indonesia` and normalized `id` values resolve to `id`;
- writes store normalized locale codes.

The settings load/save functions are injectable so tests can deterministically control restore completion and prove that early edits survive.

## Build and validation repairs

- Passenger's `pubspec.yaml` enables `flutter: generate: true`, required by `flutter gen-l10n`.
- The obsolete `synthetic-package` setting is removed from Passenger's `l10n.yaml`.
- The missing Passenger JSON preference adapter at `lib/core/storage/local_store.dart` is added using `shared_preferences`.
- Passenger CI formatting inputs are updated to remove deleted compatibility files and include the new storage adapter and settings tests.
- Root workflow path filters now include Passenger core storage and all Passenger screens.

## Validation requirements

CI must complete:
1. Passenger dependency resolution and `flutter gen-l10n`.
2. Dart formatting.
3. The localization compatibility-retirement guard.
4. Passenger analyzer and full test suite.
5. Shared localization package formatting, analysis and tests.
6. Host ARB validation and host localization generation.

A successful ARB validator alone is not evidence that Flutter code generation, analysis or tests passed. Existing host formatting and package-architecture guardrail failures are tracked separately until their respective jobs pass.
