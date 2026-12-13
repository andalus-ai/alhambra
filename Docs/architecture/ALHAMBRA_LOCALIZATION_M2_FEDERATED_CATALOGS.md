# Alhambra Localization M2 — Federated Catalog Architecture

**Status:** architecture contract and migration baseline  
**Scope:** static Flutter ARB catalogs across independently selectable Alhambra modules  
**Depends on:** M0 repository audit and M1 `alhambra_localization` foundation

## Decision

Alhambra uses **federated, module-owned localization catalogs**. Translation source files live with the capability that owns the message. The application host composes the generated delegates for the modules included in a particular product.

There is no global ARB monolith and no second runtime string-map translation engine.

## Ownership boundaries

| Resource | Owner |
|---|---|
| App shell labels, global navigation, host settings | Application host |
| Commerce, checkout, catalog and order terminology | Commerce capability |
| Finance, accounting and payment terminology | Finance capability |
| Restaurant, kitchen, menu and service terminology | F&B capability |
| Inventory and warehouse terminology | Inventory capability |
| Passenger booking and mobility terminology | Passenger/mobility capability |
| Locale selection, preference persistence and effective locale | Application host |
| Locale identity, resolution primitives and formatting helpers | Optional `alhambra_localization` package |
| Cross-module terminology definitions | Shared terminology/glossary governance; translated messages remain module-owned |

A shared capability may own a genuinely shared concept. It must not become a dumping ground for unrelated module strings.

## Recommended package layout

For a standalone package:

```text
packages/<capability>/
├── pubspec.yaml
├── l10n.yaml
└── lib/
    └── src/
        └── l10n/
            ├── arb/
            │   ├── <capability>_en.arb
            │   ├── <capability>_id.arb
            │   └── <capability>_ar.arb
            └── generated/
                └── <capability>_localizations.dart
```

For a transitional module under `modules/**`, use the same layout inside that module. Do not move catalogs into the host just because the module is currently built by the standalone Alhambra app.

Example `l10n.yaml`:

```yaml
arb-dir: lib/src/l10n/arb
template-arb-file: commerce_en.arb
output-dir: lib/src/l10n/generated
output-localization-file: commerce_localizations.dart
output-class: CommerceLocalizations
nullable-getter: false
```

Each package must use a unique generated class name and own its `gen_l10n` configuration. Enable Flutter code generation in that package's `pubspec.yaml` where required by its Flutter SDK/toolchain. Generated output is owned by that package and must never be edited manually.

## Host composition

A product host imports the generated delegate from each selected module and combines those delegates with its own shell delegate and Flutter's standard delegates.

Conceptual example:

```dart
final delegates = <LocalizationsDelegate<dynamic>>[
  ...AppLocalizations.localizationsDelegates,
  ...CommerceLocalizations.localizationsDelegates,
  ...InventoryLocalizations.localizationsDelegates,
  ...GlobalMaterialLocalizations.delegates,
  GlobalWidgetsLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
];
```

This is composition, not a central catalog. A POS product might compose shell + commerce + inventory; a restaurant product might compose shell + commerce + F&B + inventory; an accounting product might compose shell + finance. Modules not selected by the product are not imported and their catalogs are not loaded.

The host owns supported-locale policy, preference precedence/persistence, effective locale resolution/runtime switching, selected module delegates, and translation coverage reporting.

## Locale coverage and fallback

Do not assume that Flutter's generated module delegate automatically falls back when its requested locale is unsupported. A generated delegate's locale support is based on the locales generated for that catalog.

For every composed module, choose and test one of these policies:

1. **Aligned catalogs:** generate all locales supported by that product/module, even if some messages temporarily use the module's documented fallback language; or
2. **Fallback adapter:** wrap the module delegate so it resolves the requested locale to a module-supported locale before loading the generated localization object.

The adapter must preserve script/region distinctions when possible, use deterministic fallback, and be tested for exact, language, script and configured fallback cases. Do not make the entire product claim full translation coverage merely because the shell has that locale.

M1's `LocalizationCatalogDescriptor` records module ID, supported locales and fallback metadata. It does not load a catalog or wrap a generated delegate. Do not expand it into a loader without a concrete, tested requirement.

## ARB authoring rules

- Keep keys module-scoped and stable; use a module-specific prefix or generated class boundary to prevent collisions.
- Add `@key` metadata with translator descriptions for ambiguous or context-sensitive messages.
- Declare placeholder names, types and examples. Keep placeholder metadata identical across translations.
- Use ICU plural/select messages for grammatical variation; never concatenate translated sentence fragments.
- Keep each language file in the owning module. Do not put all languages into separate global files by feature.
- Preserve language/script/region distinctions such as `zh-Hans` and `zh-Hant`.
- Treat translation completeness as a per-module, per-locale measure, not a single application boolean.
- Keep business/domain data locale-neutral. Translate only at the presentation boundary.

## Dynamic translation services

Remote translation delivery, translator portals, over-the-air updates and tenant-customized terminology are not part of static ARB generation. If needed later, implement them as a separate optional capability with versioned catalogs, schema validation, trust policy, cache/expiry semantics, rollback and explicit precedence over generated resources. Never silently fetch or override translations from a plugin runtime.

## Migration policy

1. Add module-local ARB files and a unique generated class to the owning module.
2. Generate and validate the module catalog independently.
3. Add the generated delegate to the host only when the product includes that module.
4. Migrate call sites from legacy maps/providers to generated localizations.
5. Preserve compatibility facades until all consumers and persisted locale behavior are verified.
6. Remove legacy maps/providers only in a separate reviewed change with call-site and test evidence.

The existing Passenger flat-map implementation is legacy migration scope, not a model for new modules. Its call sites and preference synchronization must be traced before replacement.

## Product composition examples

| Product profile | Catalogs composed |
|---|---|
| POS | Host shell + Commerce + Inventory |
| Restaurant | Host shell + Commerce + F&B + Inventory |
| Accounting | Host shell + Finance |
| Workforce-only | Host shell + Workforce |
| Project + Finance | Host shell + Project + Finance |

These are composition examples; actual imports follow the product's selected capability graph.

## Validation checklist

- Every ARB file parses as JSON and declares the correct `@@locale`.
- Translation files within one module have compatible key sets.
- Placeholder names/types and plural/select structures match the template.
- Each module can run `flutter gen-l10n` independently.
- Generated output is deterministic and committed or generated according to that package's established policy.
- Product host tests prove only selected module delegates are composed.
- Locale fallback tests cover unsupported module locales and script-sensitive locales.
- RTL and accessibility checks are run for locales that require them.
- CI reports missing translations per module/locale without hiding them behind host-wide coverage.

## Deferred

- Migrating Passenger's existing flat maps and Riverpod provider.
- Wiring host locale preference persistence and runtime switching.
- Implementing a generic fallback-delegate adapter; first align concrete module requirements and test behavior.
- Remote translation management and tenant-specific translation overlays.
- Full translation completeness dashboard and translator workflow.
