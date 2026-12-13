# Passenger module contributor guidance

This file supplements `modules/AGENTS.md` for the standalone Passenger Flutter application.

## Localization

- Passenger-owned static UI strings live in `lib/localization/arb/passenger_*.arb`; the Passenger module owns its key namespace, placeholders, descriptions and locale coverage.
- Run `flutter gen-l10n` from `modules/passenger` after editing ARB resources. Do not hand-edit the generated localization API.
- Register only the Passenger catalog in the Passenger host. A different product profile must not load this catalog unless it includes Passenger.
- Use `PassengerLocalizations.of(context)` for new presentation code. Keep domain/provider/service contracts locale-neutral.
- `app_strings.dart`, `AppLocale`, `locale_provider.dart` and `WidgetRef.tr(key)` are compatibility-only. Do not add new call sites or translated values to them.
- Keep locale preference persistence in the existing Passenger settings/local-store boundary. Store normalized BCP 47 locale codes, and retain explicit migration for historical display-name values.
- Add every message to all Passenger ARB locales and validate key parity. Use ICU placeholders/plural/select for dynamic text.
- Do not infer timezone, currency, measurement, calendar or jurisdiction from the UI locale.
- Test generated delegate loading, locale coverage, fallback behavior and persisted locale migration.

## Validation

Run `flutter pub get`, `flutter gen-l10n`, `dart format --output=none --set-exit-if-changed .`, `flutter analyze --fatal-infos`, `flutter test --coverage`, and the Android debug build from this module directory.
