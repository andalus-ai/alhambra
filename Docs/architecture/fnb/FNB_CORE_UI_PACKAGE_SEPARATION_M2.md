# F&B Core and UI package separation — M2

## Decision

Separate shared F&B code/core from reusable Flutter components as two independently consumable layers. Keep the current `ky_fnb_core` package as a temporary compatibility facade while the split is introduced. Do not move every Restaurant or Kitchen model into shared core: domain ownership remains with the capability that owns the behavior.

Target package roles:

| Package | Responsibility | Runtime dependency rule |
|---|---|---|
| `ky_fnb_domain` | Shared F&B vocabulary and pure business contracts only | Dart SDK; no Flutter, Alhambra UI, storage, network or app shell |
| `ky_fnb_ui` | Shared atomic Flutter components built from domain values | Flutter + `ky_fnb_domain` + `alhambra_ui` |
| `ky_fnb_core` | Transitional compatibility facade and migration exports | May depend on both new packages; not the pure domain layer |
| `ky_restaurant` | Restaurant composite capability and compatibility facade | May depend on shared domain/UI; owns restaurant workflows |
| `ky_kitchen` | Kitchen composite capability and compatibility facade | May depend on shared domain/UI; owns preparation workflows |
| `ky_restaurant_kitchen` | Optional neutral integration contracts | Shared domain only; no Restaurant/Kitchen UI dependency |

The facade is deliberately not called pure core. New core consumers must depend on `ky_fnb_domain`; new component consumers depend on `ky_fnb_ui`. This prevents a compatibility dependency from contaminating the clean dependency direction.

## Current evidence

The current `ky_fnb_core` manifest depends on Flutter and `alhambra_ui`. Its public barrel exports both model files and six widget files. This confirms the package currently mixes framework-independent vocabulary with Flutter presentation.

Current widget exports:
- `attention_banner.dart`
- `metric_chip.dart`
- `recipe_production_attention_banner.dart`
- `recipe_production_status_visuals.dart`
- `status_badge.dart`
- `status_pill.dart`

Current model exports include service context/status/alerts, dietary tags, menu/recipe read models, station pressure/filter vocabulary and attention signals. Some models may be capability-specific or presentation-oriented despite living in the shared package. They are not automatically accepted into `ky_fnb_domain`.

## Separation rules

### Domain/core

- Use immutable values, enums, policies, ports and deterministic pure functions.
- Keep framework-neutral time, IDs and serialization contracts explicit.
- No `package:flutter/*`, `package:alhambra_ui/*`, widget, BuildContext, ThemeData, Navigator, provider, storage driver, Dio, SQLite or application-shell import.
- Do not import UI packages, capability screens or host adapters.
- Do not move a model into shared F&B domain merely because multiple packages currently import it. Confirm shared ownership and stable semantics first.

### UI/components

- Atomic components: status pill/badge, metric chip, attention indicator/banner, compact station/service status visuals.
- Composite components: production attention panel and other domain-facing workflow widgets assembled from atoms.
- UI may map domain states to visual styles; domain must not expose Flutter color/icon/widget types.
- UI components must support responsive constraints and accessible labels/semantics. Host screens own navigation, route registration, authorization and workspace lifecycle.
- Reuse `alhambra_ui` primitives rather than creating parallel design-system atoms.

### Capability-specific packages

- Restaurant owns reservation, floor/table/seating and service workflow models/policies.
- Kitchen owns tickets, station workflow, dispatch/revision/sync and handoff models/policies.
- A shared DTO is not a reason to merge ownership. Cross-capability communication uses explicit integration contracts and host adapters.
- `ky_restaurant` and `ky_kitchen` remain composite/compatibility packages; their screen/panel widgets are not all moved into shared `ky_fnb_ui`.

## Migration sequence

1. **M2 — boundary and import closure:** classify each current `ky_fnb_core` export as Domain, UI, Capability-owned, Presentation-only, or Legacy. Record all transitive imports and consumers. Confirm package manifest and CI implications.
2. **M3 — create pure domain package:** move only verified shared domain files to `ky_fnb_domain`; update their internal imports; add focused pure-Dart tests. Do not copy/duplicate implementations. Keep old package import paths forwarding to the new canonical source where Dart export rules permit.
3. **M4 — create shared UI package:** move the six shared widgets to `ky_fnb_ui`; make them depend on `ky_fnb_domain` and `alhambra_ui`; preserve the old widget barrel through facade exports.
4. **M5 — migrate consumers:** switch Restaurant, Kitchen and integration packages to explicit domain/UI dependencies only where used. Retain compatibility facade dependencies for external consumers until a deprecation window is agreed.
5. **M6 — capability UI/core decomposition:** only after M2 consumer tracing, introduce Restaurant/Kitchen domain and UI packages if independent release/adoption/test isolation justifies them. Keep composites in their existing capability facades.

## Compatibility contract

- Preserve `package:ky_fnb_core/ky_fnb_core.dart` exports during the migration.
- Keep existing widget class names, constructors, semantics, theming and layout behavior stable.
- Keep existing model names, enum values, JSON keys, SQLite fields and serialized representations stable.
- Do not change public barrel paths, route IDs, provider registrations or plugin activation in the same change as a domain move.
- Use forwarding exports, adapters and migration tests. Remove a legacy export only in a separately reviewed breaking-change milestone after repository and downstream consumer evidence.

## M2 classification register

| Existing source group | Proposed destination | M2 status |
|---|---|---|
| `src/widgets/*` (six public widget exports) | `ky_fnb_ui` | UI classification confirmed; move gated on complete import/test/consumer trace |
| `dietary_tag.dart` | `ky_fnb_domain` candidate | Likely shared vocabulary; verify consumers and naming/semantic ownership |
| `service_status.dart`, `service_alert*.dart`, `service_context.dart` | `ky_fnb_domain` candidates | Verify if service lifecycle is genuinely cross-capability and Flutter-free |
| `attention_signal*.dart` | Domain or presentation classification | Inspect whether values encode business facts or dashboard presentation |
| `kitchen_station*.dart` | Kitchen capability or shared domain | Prefer Kitchen ownership unless another capability has a real independent contract |
| `menu*.dart`, `recipe*.dart` | Commerce/Menu or Production capability | Do not make F&B Core canonical owner of product/catalog or inventory/recipe truth |
| `focused_visible_items.dart`, `money_format.dart`, summaries/readiness helpers | Presentation or capability-owned | Do not promote presentation helpers to domain by filename |

This table is a classification hypothesis, not authorization to move files. Each row requires import and consumer evidence before implementation.

## Required M2 evidence before source movement

- For every export in `ky_fnb_core.dart`: direct imports, transitive imports, source references, and all repository package/app/example/test consumers.
- Identify private imports, relative imports crossing package boundaries, `part` directives, generated code, barrel re-exports and conditional imports.
- Record every dependency-manifest and CI workflow that must change.
- Trace public widget constructors and domain model serialization, including persisted SQLite payloads and any preferences/JSON.
- Confirm no package cycle and prove the dependency DAG: Domain → (none); UI → Domain + design system; capability composite → Domain/UI; host → capability + optional adapters.
- Add a package-boundary test/architecture guard so Flutter imports in `ky_fnb_domain` and UI imports from domain fail CI.

## Reuse and ownership

Commerce owns product/catalog/order/POS truth; Inventory owns stock and movements; Finance owns accounting truth; Payment owns payment outcomes; Customer/Identity own master identities; Workforce owns staff identity and lifecycle. Restaurant owns venue, floor, table, seating and reservation workflow. Kitchen owns preparation tickets, stations, firing, pacing and handoffs. F&B shared domain owns only genuinely shared vocabulary/contracts. Host owns trusted scope, authorization, routing, plugin activation, persistence lifecycle and concrete adapters.

## Validation

M2 is documentation and boundary definition only. No source, package manifest, route, public API or persisted representation is changed in this milestone. CI is still required; no local Flutter/Dart test result is claimed. Source movement is deferred until the import/consumer closure is complete.
