# Passenger federated localization — M5

**Status:** implementation in draft PR  
**Scope:** migrate the Passenger standalone Flutter host from hand-maintained translation maps to a module-owned generated ARB catalog while preserving current call sites.

## Reuse and ownership

- Reuses `packages/alhambra_localization` for BCP 47 locale identity; it does not create a second locale parser or formatting engine.
- Passenger owns the user-facing messages for its screens in `modules/passenger/lib/localization/arb/`.
- Passenger's standalone app host composes the Passenger delegate and supported locales in `MaterialApp.router`.
- Existing Passenger Riverpod settings remain the persistence owner. The setting is normalized to `en` or `id`; legacy display names are accepted during restore.
- No Passenger catalog is loaded by unrelated product profiles. A product includes the catalog only when it includes Passenger.

## Migration

1. Move the existing English and Indonesian values into `passenger_en.arb` and `passenger_id.arb`, retaining the existing namespace semantics through camelCase ARB identifiers.
2. Generate the `PassengerLocalizations` API using the module's `l10n.yaml`.
3. Register its delegate and supported locales in the Passenger host.
4. Keep `AppLocale`, `localeProvider`, and `WidgetRef.tr(key)` as deprecated compatibility facades. The facade resolves against generated catalog getters; it contains no translated string values.
5. Keep settings persistence backward-compatible with historical `English` and `Bahasa Indonesia` values while writing locale codes going forward.

## API guidance

- New presentation code should use `PassengerLocalizations.of(context)` and generated getters.
- New static messages must be added to every Passenger ARB locale with matching message keys and descriptions.
- Use ICU placeholders, plural and select messages for dynamic or grammatical content; do not concatenate translated sentence fragments.
- Keep domain models, provider errors and service contracts locale-neutral. Localize structured errors at the presentation boundary.
- Keep the generated localization API in the Passenger module; never copy it into the application-wide catalog.

## Compatibility retirement criteria

The legacy facade may be removed only after:
- All `ref.tr(...)` call sites under Passenger are migrated to context-scoped generated localization access.
- The locale provider is no longer consumed by Passenger UI.
- The settings screen and persisted locale migration tests cover fresh installs and existing stored values.
- Repository-wide searches show no imports of `app_strings.dart` or `locale_provider.dart` outside approved compatibility tests.

## Validation

- ARB JSON and message-key parity can be checked without Flutter.
- CI runs `flutter gen-l10n`, format, analyze, tests and the Android debug build from `modules/passenger`.
- Do not claim the Flutter checks passed until the corresponding GitHub Actions run completes successfully.
