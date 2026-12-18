# Passenger context-scoped localization — M6

**Status:** implementation in stacked draft PR  
**Parent:** M5 Passenger federated catalog migration  
**Scope:** move every existing Passenger legacy `WidgetRef.tr(key)` presentation call site to the generated, context-scoped `PassengerLocalizations` API.

## Implementation

- Migrated Settings, Login, Register, OTP verification, Account menu and Maps location screens to `PassengerLocalizations.of(context)`.
- Replaced 47 legacy key lookups across those six screens with generated getters.
- Removed legacy `locale_provider.dart` imports from those migrated screens. The Settings screen retains `AppLocale` / locale preference compatibility only for the existing language picker; the host still owns locale persistence and runtime locale selection.
- Added `scripts/check_localization_usage.py`, which fails when legacy `ref.tr(...)`, `widgetRef.tr(...)` or `WidgetRef.tr(...)` calls reappear under Passenger `lib/screens` or `lib/widgets`.
- Added the guard to the root localization workflow and expanded path filters to cover all Passenger screens and the guard script.

## Boundaries retained

- ARB catalogs and generated localization classes remain owned by Passenger.
- `alhambra_localization` remains the shared locale identity foundation.
- No domain/provider/service contract is made dependent on Flutter localization.
- This milestone does not yet remove `AppLocale`, the locale provider, or the compatibility facade. The host and settings preference migration must be completed and verified before those APIs are deleted.

## Validation

- Source-level migration check: 47 known legacy calls replaced; migrated files no longer contain `ref.tr(...)`.
- The new guard runs in CI before Passenger analysis.
- Flutter code generation, formatting, analyzer, widget tests and Android build must pass in GitHub Actions before this milestone is considered complete. Do not infer CI success from source inspection.
