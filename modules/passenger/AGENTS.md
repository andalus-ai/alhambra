# Passenger module contributor guidance

This file supplements `modules/AGENTS.md` for the standalone Passenger Flutter application.

## Localization

- Passenger-owned static UI strings live in `lib/localization/arb/passenger_*.arb`; the Passenger module owns its key namespace, placeholders, descriptions and locale coverage.
- Run `flutter gen-l10n` from `modules/passenger` after editing ARB resources. Do not hand-edit the generated localization API.
- Register only the Passenger catalog in the Passenger host. A different product profile must not load this catalog unless it includes Passenger.
- Use `PassengerLocalizations.of(context)` for new presentation code. Keep domain/provider/service contracts locale-neutral.
- Use `PassengerLocalizations.of(context)` for every translated widget string. The old `app_strings.dart`, `AppLocale`, `locale_provider.dart` and `WidgetRef.tr(key)` compatibility API has been removed; do not reintroduce it.
- Keep locale preference persistence in `AppSettings.language`, normalized to the supported BCP 47 language code. The application host derives `MaterialApp.locale` directly from this setting; do not add a parallel locale provider.
- Add every message to all Passenger ARB locales and validate key parity. Use ICU placeholders/plural/select for dynamic text.
- Do not infer timezone, currency, measurement, calendar or jurisdiction from the UI locale.
- Test generated delegate loading, locale coverage, fallback behavior and persisted locale migration.

## Validation

Run `flutter pub get`, `flutter gen-l10n`, `dart format --output=none --set-exit-if-changed .`, `flutter analyze --fatal-infos`, `flutter test --coverage`, and the Android debug build from this module directory.

## Context-scoped localization migration

- Passenger presentation code under `lib/screens` and `lib/widgets` must use `PassengerLocalizations.of(context)` and generated getters; do not use `WidgetRef.tr(key)`.
- Keep the legacy key facade only for unmigrated consumers while the migration is in progress. The CI guard prevents new legacy call sites in presentation code.
- When a screen is migrated, remove its `locale_provider.dart` import unless it explicitly owns a locale preference control. Do not read global locale state to translate ordinary UI.
- Add or update English and Indonesian ARB entries together for new Passenger-owned copy, then run `flutter gen-l10n`.

## Settings restoration

- `SettingsNotifier` restores asynchronously. Preserve fields edited before restoration completes; merge restored values only into fields that have not been edited locally.
- Keep persistence behind the injectable settings load/save boundary so restore-order behavior can be tested deterministically.
- Do not bypass `LocalStore` from presentation code.
