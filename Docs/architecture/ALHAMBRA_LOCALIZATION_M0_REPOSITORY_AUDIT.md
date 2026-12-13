# Alhambra Localization / Internationalization Repository Audit (M0)

**Date:** 2026-12-13  
**Repository:** `andalus-ai/alhambra`  
**Audited ref:** `main`  
**Audit scope:** repository tree, root and module guidance, current host localization files, passenger localization implementation, locale settings placeholder, and package manifests.  
**Status:** initial repository audit; not a complete call-site or runtime behavior audit.

## Executive summary

Alhambra has localization-related code, but it is fragmented and not yet a reusable platform capability.

The current state contains three distinct patterns:

1. The transitional standalone host has Flutter `gen_l10n` configuration and generated `AppLocalizations` delegate classes for `en`, `ar`, and `id`.
2. The passenger module has a separate hand-maintained `AppLocale` enum, flat English/Indonesian maps, a Riverpod `StateProvider`, and a string-key fallback.
3. The legacy design-system locale settings page is a placeholder and is not connected to the host localization mechanism.

The generated host ARB templates are both empty (zero-byte files). The generated locale classes therefore expose no application translation messages. The host `MaterialApp` currently does not register the generated delegates or supported locales. Consequently, the presence of generated files and a locale configuration does not establish a working, end-to-end host localization experience.

No dedicated `packages/alhambra_localization` package exists in the audited repository tree. The maintained `alhambra_ui` package depends only on Flutter, meta and `alhambra_core`; `alhambra_core` remains UI-independent. This is a useful dependency boundary to preserve.

## Evidence and findings

### 1. Transitional host localization

Files inspected:

- `alhambra/pubspec.yaml`
- `alhambra/l10n.yaml`
- `alhambra/lib/config/translations/app_en.arb`
- `alhambra/lib/config/translations/app_id.arb`
- `alhambra/lib/config/translations/app_localizations.dart`
- `alhambra/lib/config/translations/app_localizations_{ar,en,id}.dart`
- `alhambra/lib/main.dart`

Findings:

- The host opts into Flutter localization generation with `flutter: generate: true` and depends on `flutter_localizations`.
- `l10n.yaml` points to `lib/config/translations`, uses `app_en.arb` as the template, and lists `en`, `ar`, and `id`.
- Both `app_en.arb` and `app_id.arb` are zero bytes. There is no authored translation catalog content in those templates.
- Generated classes exist for Arabic, English and Indonesian, but the inspected generated classes contain no translated message getters.
- `AppLocalizations.supportedLocales` lists language-only `en`, `ar`, and `id`; there is no regional locale policy yet.
- `AlhambraApp.build` returns a `MaterialApp` with title, theme and home only. It does not wire `AppLocalizations.localizationsDelegates` or `AppLocalizations.supportedLocales`.
- The host's locale preference, persistence, resolution and runtime switching are not connected in the inspected app entry point.

Assessment: this is an incomplete host-localization scaffold, not a shared reusable localization foundation.

### 2. Passenger's independent localization implementation

Files inspected:

- `modules/passenger/pubspec.yaml`
- `modules/passenger/lib/localization/app_strings.dart`
- `modules/passenger/lib/localization/locale_provider.dart`

Findings:

- Passenger defines its own `AppLocale { en, id }` and locale metadata.
- It owns flat maps of string keys to translations in the module.
- Its own `translate` helper falls back to English and then to the raw key.
- Its own Riverpod `StateProvider` owns the selected locale.
- The source comments explicitly state that the implementation intentionally omits pluralization/ICU support.
- The provider comments say persistence is delegated to settings synchronization, but the locale provider itself is not a persistent shared preference abstraction.
- The passenger package independently pins an `intl` dependency, while the host uses generated Flutter localization. This is not by itself proof of duplicated formatting logic, but it demonstrates independent localization dependency management.

Assessment: this is a module-local localization mechanism and must be migrated through a compatibility period rather than copied into the new shared package.

### 3. Legacy locale settings UI

File inspected:

- `design_system/components/profile/views/setting_locale_page.dart`

Finding:

- The page is a placeholder that renders a literal `SettingLocalepage` string. It is not a functional locale picker and has no connection to a locale contract or persistence boundary.

### 4. Package architecture

Files inspected:

- `AGENTS.md`
- `modules/AGENTS.md`
- `design_system/components/AGENTS.md`
- `packages/alhambra_core/pubspec.yaml`
- `packages/alhambra_ui/pubspec.yaml`
- `packages/alhambra_plugin_api/pubspec.yaml`
- `packages/alhambra_sdk/pubspec.yaml`

Findings:

- Root guidance explicitly makes `alhambra/` a transitional standalone host, not the public package boundary.
- `modules/**` is explicitly transitional and heterogeneous; a nested package is not automatically plugin-ready.
- `alhambra_core` is a small, non-Flutter package. Keep it that way unless a truly UI-independent locale primitive is demonstrated to belong there.
- `alhambra_ui` is presentation-only and currently has no localization package dependency. Keep that optionality; UI must not force every consumer to adopt a translation runtime.
- Plugin APIs/runtime should not become a second localization engine. Plugin translation contribution must be an optional, host-composed capability with stable ownership and lifecycle semantics.
- The repository currently has no dedicated localization package path in the audited tree.

## Consolidated gap matrix

| Capability | Observed state | Gap |
|---|---|---|
| Shared locale contract | No dedicated package found | Define canonical BCP 47 locale identity and preferences |
| Host translation catalogs | Empty ARB templates | Add real catalog resources and generation checks |
| Runtime host integration | Delegates not wired in inspected `MaterialApp` | Add host composition and language switching |
| Module localization | Passenger has its own map/provider | Migrate to shared contracts without making Passenger mandatory |
| Locale preference persistence | No shared contract found | Host-owned persistence adapter and explicit precedence |
| Fallback policy | Passenger English/key fallback; host generated lookup throws for unsupported locale | Define deterministic language/region fallback |
| Plural/select formatting | Passenger explicitly lacks ICU pluralization | Use ICU-compatible message semantics |
| Formatting | Host and passenger manage dependencies independently | Define optional locale-aware date/number/currency/measurement services |
| RTL | Arabic listed in generated host locales | Verify actual layout mirroring and bidirectional text behavior |
| Locale settings UI | Legacy page is placeholder | Reusable, host-driven settings contribution |
| Plugin catalogs | No shared localization extension contract found | Design after reviewing plugin API and lifecycle contracts |
| Translation CI | No localization-specific validation identified in inspected tree | Validate ARB syntax, key parity, placeholders, plural rules and coverage |

## Target architecture decisions

1. **Create one optional package:** `packages/alhambra_localization`. It should own reusable Flutter-facing localization contracts and adapters. Do not put Flutter localization dependencies in `alhambra_core`.
2. **Keep UI optional:** `alhambra_ui` must not require the localization package merely to render. Reusable widgets should consume localized labels from the host or standard Flutter `Localizations` context.
3. **Keep locale selection host-owned:** each application selects supported locales, resolves device/account/user preferences, persists its choice and supplies the effective locale to the widget tree.
4. **Keep catalogs independently owned:** common Alhambra resources and module catalogs remain separately composable. A Commerce-only product must not load Finance catalogs.
5. **Use generated ARB/ICU catalogs for static application resources:** do not create another flat-map translation engine. Evaluate runtime-loaded catalogs only as a separate optional adapter with explicit versioning, validation and cache behavior.
6. **Keep plugin runtime neutral:** do not make plugin lifecycle or discovery depend on translation files. Any future plugin catalog contribution is optional and must be composed by the host through a reviewed stable contract.
7. **Separate locale from regional settings:** locale, timezone, currency, measurement system, calendar and business jurisdiction are distinct preferences and must not be inferred from one another.
8. **Support regional tags:** preserve BCP 47 language/script/region identity (for example `id-ID`, `en-SG`, `zh-Hans`, `zh-Hant`) while allowing explicit language fallback.
9. **Treat RTL as layout behavior, not merely an Arabic translation:** test directionality, icons, navigation, text alignment, mixed-direction values and accessibility.
10. **Never place translations in domain entities or domain error strings:** expose stable error codes/structured data; localize at the application or presentation boundary.

## Migration sequence

### M0 (this document)
- Record current implementations and package boundaries.
- Identify compatibility and migration risks.
- Establish mandatory contributor rules.

### M1 — Shared foundation
- Add `alhambra_localization` with locale identity, locale preference, resolution/fallback contracts, catalog abstractions and formatting entry points.
- Add focused tests for canonicalization, region/script fallback, unsupported locales and deterministic preference precedence.
- Keep persistence behind a host-owned adapter.
- Do not yet move all module translation content.

### M2 — Host adoption
- Wire generated catalogs into the standalone host.
- Replace empty ARB templates with real host-owned messages.
- Add persisted locale selection and runtime switching.
- Implement the locale settings UI using host-injected state/actions.

### M3 — Module and plugin adoption
- Migrate Passenger's map/provider behind compatibility adapters.
- Define optional module catalog composition after plugin API review.
- Migrate reusable module UI incrementally and remove duplicate mechanisms only after consumers and tests are verified.

### M4 — Formatting, RTL and quality
- Consolidate locale-aware formatting entry points.
- Add Arabic/RTL and mixed-script tests.
- Add translation completeness and generated-code drift checks to CI.

## Explicit non-goals for M0

- Do not add a second localization framework.
- Do not make `alhambra_ui`, `alhambra_core`, or every plugin depend on a localization runtime.
- Do not mass-translate all modules before the shared contracts exist.
- Do not delete Passenger's current localization implementation before a compatibility migration.
- Do not treat locale as a proxy for timezone, currency, calendar, measurement system or legal jurisdiction.

## Audit limitations and next verification

This is a source-tree and targeted-file audit. The GitHub code-search index did not return usable call-site results during this pass, and no local checkout/Flutter SDK was available to run dependency resolution, generation, analyzer, widget tests or platform tests. Therefore:

- The file inventory and inspected file contents are evidence-backed.
- Repository-wide usage counts, all hardcoded-string counts, and all formatting call sites remain unverified.
- Runtime behavior and CI status remain unverified.
- M1 must perform a source-level call-site/dependency scan before finalizing public APIs.

No test or build result is claimed by this audit.
