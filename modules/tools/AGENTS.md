# Layout Builder Tooling Rules

These instructions apply to layout-builder tools under `modules/tools/**` and supplement the repository root and `modules/AGENTS.md`.

## Ownership

- `modules/tools/layout_core` contains the `alhambra_layout_core` pure-Dart geometry, legacy JSON preservation and read-only compatibility view.
- The optional `alhambra_layout_editor` (Flutter) remains a proposed package until implementation and workspace conventions are validated.
- Treat the shared layout core as a domain-neutral geometry/document contract only.
- Treat the shared editor as reusable editing interactions and extension slots.
- POS, Dashboard and Restaurant own separate component catalogs, property schemas, renderers, inspectors, data adapters and domain policies.
- Do not add POS product/cart, Dashboard KPI/query, or Restaurant floor/table/seat semantics to the shared core or shared editor UI.
- Do not assume `layout_builder`, `ky_layout_builder` or `ky_builder_shared` is canonical based on its name. Follow the current consolidation audit and contract docs.

## Reuse and dependency direction

- Before creating a model, service, widget, provider, package or adapter, search both layout-builder trees and their consumers.
- Keep the dependency direction: domain extension -> layout contracts/core; editor UI -> contracts/core; host -> selected extensions and persistence adapters.
- Shared core must be pure Dart and must not import Flutter, Riverpod, POS, Dashboard, F&B or Restaurant packages.
- Shared editor UI may use Flutter but must not depend on a concrete domain catalog or global provider.
- Use namespaced string component kinds and extension-scoped definitions; never grow a universal `ComponentType` enum or renderer switch for all domains.
- Keep editor-node IDs separate from domain entity IDs. A move/resize/duplicate operation must not mutate the referenced business entity.
- Keep persistence, authorization, tenant scope, concurrency/revisions, routing and realtime transport in the host/domain adapter.

## Compatibility and migration

- Do not bulk-move, rename or delete either existing builder tree until imports, exports, routes, providers, generated sources, persisted keys/JSON, templates, import/export and downstream consumers are traced.
- Preserve current serialized POS/Dashboard layout payloads with golden fixtures before changing codecs or defaults. Keep design-time document data separate from transient editor-session state.
- Unknown extension kinds and newer kind versions must not be coerced to a POS default. Preserve opaque payloads or report an explicit unsupported state.
- The M5 codec is the lossless JSON source of truth. M6 semantic views are read-only projections; never encode a semantic view in place of the original document.
- Do not invent defaults for absent or malformed legacy geometry. Surface diagnostics and retain the raw payload.
- Do not treat characterization fixtures as production exports. Obtain real saved-layout samples and compare against each legacy serializer before consumer migration.
- Retain compatibility exports/adapters until consumers are migrated and a deprecation window is documented.
- Do not invent or add a `ky_builder_shared` dependency without locating its authoritative package/workspace owner.
- Do not claim local undo is durable audit or collaboration is conflict-safe without a defined revision/merge protocol.

## Extension quality

- Component definitions own namespaced kind, kind version, property schema/defaults and domain placement validation.
- Renderer and inspector contributions belong to the Flutter extension layer, not the pure-Dart core.
- Registration is host/editor-instance scoped; reject duplicate extension IDs and component kinds deterministically.
- Renderer code receives immutable view data and narrow injected callbacks/ports; it must not read global providers or perform direct persistence/network/auth operations.
- Dashboard charts should reuse the existing Tenun integration; do not add a competing chart engine to layout tooling.
- Restaurant physical validation (capacity, clearance, access routes, walls/doors) belongs to Restaurant spatial domain services, not generic rectangle geometry.

## Required checks

For layout tooling changes:
1. Read the M0 foundation audit, M1 contracts, M2 consumer audit and M3 architecture docs.
2. Trace all current consumers and persisted formats before public API or source-path changes.
3. Add geometry, legacy codec and semantic-view tests. Require real saved-layout fixtures before migration.
4. Run formatter, analyzer and tests in the actual owning package/workspace.
5. Report unrun source graph, Flutter platform or integration checks explicitly.

M4-M6 add pure-Dart source and authored tests. They must not be described as runtime-verified until Dart formatting, package resolution, analysis and tests run in the owning checkout. A structural JSON round trip or semantic projection is not proof of runtime compatibility.
