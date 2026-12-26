# Standalone host contributor guidance

This file refines the repository-level `AGENTS.md` for the transitional Flutter host in `alhambra_app/`.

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

## Deployment profile bootstrap

- The application host owns deployment configuration and must resolve `ALHAMBRA_PROFILE` before opening storage, constructing providers or starting plugins.
- Use the pure-Dart `alhambra_profile` contract through `core/deployment/alhambra_deployment_profile.dart`; never read environment state from the framework profile package.
- Pass only non-secret profile identifiers through Dart defines. Never embed credentials, tokens or private keys in Flutter build configuration or assets.
- Inject the immutable context through `deploymentProfileContextProvider`; do not create a second profile registry or plugin lifecycle.
- Only attest capabilities after the concrete host adapter and its required guarantees are configured and tested. Package dependencies and UI visibility are not evidence or authorization.
- Keep `AlhambraEdition` licensing separate from deployment profiles and Flutter debug/profile/release build modes.
- Demo is enabled only after its isolated seed and reset service succeed; staging and production remain blocked until their infrastructure milestones establish the required capabilities.

## Demo deployment data

- Demo uses a separate `alhambra/demo/<edition>` storage directory and a dedicated `alhambra_demo_data` box.
- Seed only synthetic, deterministic fixtures with stable IDs and a versioned manifest; preserve completed demo edits across normal restarts.
- Reset may clear only the dedicated demo-data box. Never call application-wide Hive/database deletion or touch development, staging, production or external backend data.
- Attest `data.sample` and `data.demo_reset` only after seeding and reset-service construction succeed.
- Keep generic host fixtures separate from domain-owned aggregates; future plugins must contribute through their own explicit fixture/reset contracts.

## Validation

Run ARB validation, `flutter gen-l10n`, formatting, host analysis and localization tests. The standalone host currently has an external local path dependency; report dependency-resolution limitations instead of claiming a complete host validation.

## Demo fixture contributions

- Plugins may opt into demo seeding by implementing `DemoDataContributor` from `alhambra_plugin_api`.
- Use the plugin's stable ID as the contributor namespace and increment its fixture schema version when serialized fixture structure changes.
- Return deterministic, side-effect-free fixtures with stable local IDs; every payload must explicitly set `synthetic: true`.
- Never include real customer data, credentials, personal data, production endpoints or external reset operations.
- The host owns persistence, namespace reconciliation and reset. Plugin contributors must not clear shared storage or perform I/O while describing fixtures.
- Keep fixture schemas aligned with canonical domain models and serialization contracts; do not create demo-only duplicate business models.

## Profile-specific plugin composition

- Use `demoDomainPluginFactory` only for plugins that require demo fixture reads; the host invokes it only after resolving the demo profile and passes a read-only `DemoDataNamespaceReader`, never the backing store.
- Production and staging plugins must be supplied through explicit host composition with authorized production readers/adapters. Never substitute demo readers as implicit fallbacks.
- Share the same selected plugin instances between fixture discovery and plugin lifecycle loading.
- Keep host demo adapters read-only and namespace-scoped; reject malformed or non-synthetic fixture records.
- Test both demo fixture rendering and production injected-reader retention.
