# Localization and internationalization guidance

Localization is an optional shared infrastructure capability. It must not make plugin API/runtime or neutral UI depend on an ARB parser, translation loader or global localization singleton.

## Ownership

- Keep locale identity and shared formatting contracts in the optional localization foundation.
- Keep domain entities, domain errors and provider contracts locale-neutral. Localize stable codes/structured values at application or presentation boundaries.
- The application host owns the selected/effective locale, locale persistence and supported-locale policy.
- Use host-provided localized labels and standard Flutter localization context at UI boundaries.

## Federated catalogs

- Store static translation resources beside the module that owns the user-facing concept; do not grow one application-wide ARB file with module-specific keys.
- Use module-local ARB directories and `l10n.yaml`; use a unique generated localization class name per module.
- The module owns source ARB files, message descriptions, placeholder types, plural/select semantics, supported-language coverage and generated delegate API. Generated code stays in that module's source tree and is never hand-edited.
- A standalone module host composes its own delegate. A product host includes a delegate only when it composes that module.
- The host explicitly handles locale coverage differences. Every composed delegate must support the effective locale or use a tested fallback adapter mapping to that module's declared fallback. Never assume generated delegates automatically fall back across arbitrary module locale sets.
- Keep shared shell messages in the host or a genuinely shared capability. Do not duplicate common keys into every module. Govern shared terminology centrally as glossary/terminology metadata, not by centralizing translated strings.
- Use stable module-scoped key namespaces and ICU placeholders/plurals/selects. Avoid sentence-fragment concatenation and runtime string-map engines.
- Measure translation completeness per module and locale. Expose incomplete coverage and apply documented fallback.
- Keep dynamic/remote translation delivery separate from static ARB. It requires a separate versioned, validated, cache-aware optional capability and must not silently override generated catalogs.
- During migration, retain legacy maps/providers behind compatibility facades until imports, persisted preference behavior, widget call sites and tests are migrated.

## Locale correctness

- Use generated ARB/ICU-compatible resources for static catalogs; validate placeholders, plural/select semantics and key parity.
- Preserve BCP 47 language, script and region information. Define deterministic fallback; never collapse script-specific locales such as `zh-Hans` and `zh-Hant`.
- Locale, timezone, currency, measurement system, calendar and legal/business jurisdiction are separate settings. Never infer one from another.
- Design and test RTL and bidirectional text explicitly; translating strings alone does not establish RTL support.
- Add translation completeness, generated-code drift, locale fallback, formatting, accessibility and RTL regression tests as the capability matures.
- Trace imports, providers, persisted preference keys, generated files, settings UI and module consumers before deleting legacy localization code.

Canonical references: [federated localization architecture](../architecture/localization/), [capability map](../capabilities/README.md).
