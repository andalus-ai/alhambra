# alhambra_localization package guidance

These rules supplement the repository root `AGENTS.md`.

## Ownership and boundaries
- This package is an optional Flutter-facing localization capability. It does not own application locale policy, user/account preference precedence, persistence, product terminology or translation content.
- The application host owns the effective locale, supported locale set, persistence, runtime switching and composition of generated delegates.
- Each module owns its ARB resources and generated localization delegate. A host includes only catalogs for modules it ships.
- Keep `alhambra_core` UI-independent. Do not move Flutter `Locale`, `LocalizationsDelegate` or `intl` formatting dependencies into core.
- Do not make `alhambra_ui` or plugin runtime depend on this package. Consumers opt in at the application composition boundary.

## API rules
- Preserve language, script and region identity. Never collapse script-specific locales as a generic language fallback.
- The current LocaleTag parser intentionally supports language, optional script and optional region only; do not silently strip BCP 47 variants or extensions. Expand support only with tests and documented canonicalization.
- Locale resolution must be deterministic and limited to locales actually shipped by the host.
- Keep locale separate from timezone, currency, measurement, calendar and business jurisdiction.
- Formatting APIs are display-only. They must not perform FX conversion, accounting rounding, timezone conversion or statutory calculations.
- Translation messages must use generated ARB/ICU-compatible resources. Do not add a parallel flat-map or string-concatenation translation engine.
- Do not add global mutable locale state, hidden service locators or package-owned preference storage.

## Validation
- Test locale parsing/canonicalization, script/region fallback, unsupported-locale fallback and invalid configuration.
- Test number/date/currency formatting using explicit locale and currency code.
- Run formatter, analyzer and Flutter tests for this package. Report environment limitations exactly; do not claim unrun checks passed.
