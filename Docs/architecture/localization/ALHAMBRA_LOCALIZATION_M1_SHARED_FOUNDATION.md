# Alhambra Localization M1 — Shared Foundation

**Status:** Implemented in the M1 branch; validation pending in an environment with the repository's supported Flutter SDK.

## Package

`packages/alhambra_localization` is an optional Flutter-facing package. It does not modify `alhambra_core`, `alhambra_ui`, plugin API or plugin runtime dependency graphs.

## Public contracts

- `LocaleTag`: canonical language/script/region identity. It accepts language, optional script and optional region subtags, normalizes case and underscore separators, and rejects unsupported variants/extensions instead of silently dropping them.
- `LocalePreference`: explicit locale or follow-system intent. It intentionally has no persistence or global state.
- `AlhambraLocaleResolver`: deterministic resolution against the host's supported locales: exact match, language+script match, language-only match, then configured fallback.
- `LocalizationCatalogDescriptor`: immutable module metadata for supported locales and module fallback. It does not load catalogs.
- `AlhambraLocalizationConfig`: immutable host composition inputs for supported locales, fallback and generated delegates.
- `AlhambraLocaleFormatters`: explicit-locale display formatting for decimal, currency, percent, date, time and date-time values.

## Composition model

The host owns:
- supported locale policy and effective locale;
- precedence between explicit app, user, account, workspace and device preferences;
- preference persistence and runtime switching;
- generated ARB catalogs and module delegate composition;
- timezone, currency, measurement and calendar preferences.

Modules own their translation resources and generated delegates. The host includes only delegates for selected modules. This keeps product compositions independent and prevents unused module translations from becoming mandatory dependencies.

## Formatting boundaries

Currency formatting requires an explicit ISO currency code. Locale does not imply currency. Formatters are presentation helpers only; they do not perform currency conversion, business rounding, timezone conversion or statutory calculations.

## Current limitations

- LocaleTag supports the language/script/region subset, not the complete BCP 47 registry, variants or extensions.
- Static translations remain generated through Flutter `gen_l10n`; this package is not a dynamic catalog loader or translation-management service.
- Host persistence, preference precedence, settings UI and runtime switching are intentionally deferred to M2.
- RTL correctness requires widget-level layout and accessibility verification; Arabic locale identity alone is not proof of RTL readiness.

## Validation plan

Run in the package directory:

```sh
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
```

No validation result is claimed until these commands run against the intended Flutter/Dart toolchain.
