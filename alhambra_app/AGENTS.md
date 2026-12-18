# Standalone host contributor guidance

This file refines the repository-level `AGENTS.md` for the transitional Flutter host in `alhambra/`.

## Host locale preference

- The host owns locale preference persistence, effective locale selection and runtime switching.
- Reuse the existing `alhambra_prefs` Hive box; do not add a second preferences database or put Hive/Riverpod dependencies into `alhambra_localization`.
- Persist a versioned key and normalized BCP 47 tag. The literal `system` means follow device locale; absence also means system.
- Validate explicit selections against `AppLocalizations.supportedLocales`. A malformed or unsupported restored value must safely fall back to system resolution.
- Apply an explicit locale through `MaterialApp.locale`; keep `localeListResolutionCallback` for system mode.
- Serialize preference writes; publish a new in-memory choice only after its persistence succeeds.
- Do not infer timezone, currency, measurement, calendar or legal jurisdiction from the locale.
- Keep shell strings in host ARB catalogs and use generated localization accessors in host UI. Module catalogs remain owned by their modules.
- Keep locale settings reachable on compact and wide layouts. Verify keyboard, screen-reader and RTL behavior as the shell evolves.
- Tests must cover system default, explicit selection, restart restoration, unsupported legacy values, write failure and rapid consecutive selections.

## Validation

Run ARB validation, `flutter gen-l10n`, formatting, host analysis and localization tests. The standalone host currently has an external local path dependency; report dependency-resolution limitations instead of claiming a complete host validation.
