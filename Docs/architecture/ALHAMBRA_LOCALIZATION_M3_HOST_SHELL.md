# Alhambra Localization M3 — Host Shell Catalog

**Status:** host integration implementation  
**Scope:** the standalone `alhambra/` Flutter host shell only  
**Depends on:** M0 audit, M1 shared localization foundation and M2 federated catalog architecture

## Delivered

- The host now depends on the optional `alhambra_localization` package.
- The host-owned ARB catalog contains only application metadata: app name and short description.
- English (`en`), Indonesian (`id`) and Arabic (`ar`) shell catalogs are authored independently in `alhambra/lib/config/translations/`.
- `MaterialApp` registers generated host delegates and supported locales.
- Host locale-list resolution uses `AlhambraLocalizationConfig` with English as the deterministic fallback.
- The application title is resolved from the generated host localization catalog.
- The localization workflow validates ARB JSON, locale tags, message-key parity and placeholder contracts.

## Ownership

These ARB files belong to the standalone application shell. They are not a place for Commerce, Finance, Passenger, F&B or other module messages. Those capabilities keep their own catalogs and generated delegates, composed only by product hosts that include them.

## Locale policy

The shell currently declares `en`, `id` and `ar` in `alhambra/l10n.yaml`. The generated catalog is the source of the host's supported locale list. Unsupported device locales resolve to English.

This milestone follows the system locale through Flutter's locale-list resolution. A user-selectable, persisted override and settings UI are intentionally deferred to M4.

Arabic is registered through Flutter's standard localization delegates, which provide locale-sensitive text direction for supported framework widgets. This does not certify every custom Alhambra widget or screen as RTL-ready; that requires separate layout and accessibility coverage.

## Validation

The host ARB contract validator runs in the localization workflow without requiring the standalone host's full dependency graph. Flutter host generation, analysis and widget tests still require the host's external local path dependencies to be available in the runner/developer environment.

## Deferred

- Persisted explicit locale preference and runtime language switching.
- Migration of Passenger's legacy flat maps/provider into a module-owned ARB catalog.
- Additional module catalogs and product-specific delegate composition.
- RTL widget/accessibility regression suite.
- Translation coverage reporting beyond key/placeholder parity.
