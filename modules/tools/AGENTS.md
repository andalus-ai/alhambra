# Layout Builder Tooling Rules

These instructions apply to layout-builder tools under `modules/tools/**` and supplement the repository root and `modules/AGENTS.md`.

## Ownership

- `modules/tools/layout_core` owns pure-Dart geometry, legacy JSON preservation, read-only compatibility views and the in-memory layout editing contract.
- The optional `alhambra_layout_editor` Flutter package remains separate from the core.
- POS, Dashboard and Restaurant own separate component catalogs, property schemas, renderers, inspectors, data adapters and domain policies.
- Do not add POS product/cart, Dashboard KPI/query, or Restaurant floor/table/seat semantics to shared core or editor UI.

## Reuse and dependency direction

- Search both existing layout-builder trees and their consumers before creating another model, provider, widget or adapter.
- Dependency direction: domain extension -> layout core/contracts; editor UI -> core/contracts; host -> selected extensions and persistence adapters.
- Shared core must remain pure Dart with no Flutter, Riverpod or vertical-domain dependencies.
- Use open namespaced component-kind strings; never add a universal component enum or global renderer switch.
- Editor-node IDs are distinct from domain entity IDs. Duplicate/move/resize/reorder must not mutate domain records.
- Keep persistence, authorization, tenant scope, server concurrency, routing and realtime transport in host/domain adapters.

## Document and history invariants

- `LayoutDocument` and `LayoutNode` are immutable editing contracts. Operations return new snapshots; never mutate an existing document or node.
- Node IDs are stable editor identities and unique within a document. Never derive them from business entity IDs.
- A duplicate receives a new editor ID and no domain entity binding by default.
- Component kinds and extension properties remain open/opaque to core.
- Local document revisions are monotonic operation counters only; do not treat them as durable audit IDs or server concurrency tokens.
- `LayoutDocumentHistory` is local undo/redo, not collaboration or durable history. New commits after undo discard redo snapshots.
- Never serialize a semantic view or local history as a replacement for the M5 lossless legacy payload.
- Do not invent defaults for missing legacy geometry; preserve raw payload and surface diagnostics.

## Extension quality

- Component definitions own kind versions, property schemas/defaults and domain placement validation.
- Renderer/inspector contributions belong to optional Flutter extensions, not pure-Dart core.
- Registration is host/editor-instance scoped; reject duplicate extension IDs and kinds deterministically.
- Dashboard charts reuse existing Tenun integration.
- Restaurant capacity, clearance, walls, doors and access routes belong to Restaurant spatial services, not generic geometry.

## Migration and validation

- Do not move/delete legacy builder trees until imports, routes, providers, persistence formats and downstream consumers are traced and characterization tests pass.
- Require real saved-layout exports and serializer comparisons before consumer migration; characterization fixtures are not production evidence.
- Run formatter, analyzer and tests in the owning package/workspace. Report checks not executed explicitly.
- M4-M7 tests are authored but must not be described as runtime-verified until run in the actual checkout.
