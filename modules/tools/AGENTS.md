# Layout Builder Tooling Rules

These instructions apply to layout-builder tools under `modules/tools/**` and supplement the repository root and `modules/AGENTS.md`.

## Ownership

- `modules/tools/layout_core` owns pure-Dart geometry, legacy JSON preservation, read-only compatibility views and the in-memory layout editing contract.
- `modules/tools/layout_editor_core` owns framework-neutral viewport, selection, snapping, arrange commands, group resize and gesture-draft primitives; it depends on `layout_core` and remains pure Dart.
- `modules/tools/layout_editor` is the optional Flutter canvas/presentation package; it owns pointer/touch routing, hit testing, accessibility, rendering and the editor-instance-scoped `LayoutComponentRegistry`. It may depend on both pure-Dart packages but must not move Flutter dependencies into either core.
- POS, Dashboard and Restaurant own separate component catalogs, property schemas, renderers, inspectors, data adapters and domain policies.
- Do not add POS product/cart, Dashboard KPI/query, or Restaurant floor/table/seat semantics to shared core or editor UI.

## Reuse and dependency direction

- Search both existing layout-builder trees and their consumers before creating another model, provider, widget or adapter.
- Dependency direction: domain extension -> layout core/contracts; editor interaction core -> layout core; `modules/tools/layout_editor` -> editor interaction core and layout core; host -> selected extensions and persistence adapters.
- The generic Flutter canvas is a fallback renderer only. Vertical modules contribute scoped renderers through `LayoutComponentRegistry`, plus their own tools/inspectors, rather than adding vertical branches to the shared canvas.
- Shared core must remain pure Dart with no Flutter, Riverpod or vertical-domain dependencies.
- Use open namespaced component-kind strings; never add a universal component enum or global renderer switch.
- Editor-node IDs are distinct from domain entity IDs. Duplicate/move/resize/reorder must not mutate domain records.
- Keep viewport transforms, selection, snapping, arrange commands and gesture drafts domain-neutral. `modules/tools/layout_editor` owns pointer/touch routing, hit testing, accessibility, keyboard controls and rendering; convert screen-space deltas to world-space deltas before invoking core gestures.
- Update gesture drafts during pointer movement and commit once on gesture completion; never persist or add undo history per pointer frame.
- Keep the editor mobile-first: touch targets and pointer gesture arbitration are first-class; do not assume mouse/keyboard-only interaction. Resize handles need generous screen-space hit targets; arrange commands must remain reachable through visible buttons as well as keyboard shortcuts. Provide meaningful canvas semantics and progressively add per-node accessibility actions.
- Grid and smart alignment snapping are editor-only geometry aids. Alignment targets exclude selected nodes and use a configurable world-unit threshold; never treat them as physical clearance, circulation, accessibility or Restaurant placement validation.
- Keep persistence, authorization, tenant scope, server concurrency, routing and realtime transport in host/domain adapters.
- Layer visibility and locking are generic editor-node metadata; hidden nodes are not painted or hit-tested, and locked nodes are painted but excluded from direct selection/geometry gestures. Layer reordering changes document draw order in one revision. Do not interpret these flags as domain authorization or operational state.
- Object names are optional editor labels; component kind remains the extension dispatch key. Flat group IDs are editor-only visual metadata, not nested domain aggregates. Group/ungroup, multi-duplicate and multi-delete must be atomic document operations.
- Duplicate nodes receive new editor IDs, preserve visual properties and labels, reset to visible/unlocked, and clear domain entity and group references. Never duplicate business records from the shared editor.
- Undo/redo is local snapshot history. Preserve it when the host echoes the exact document snapshot emitted by the editor; reset only when an external document snapshot replaces the editor's current state. Hosts still own durable persistence and concurrency.
- Names and group metadata are in-memory until a versioned canonical persistence schema and migration are defined. Asset palette/inspector previews use the M14d host-resolved resolver contract; canvas image/background nodes, opacity, folders/hierarchical groups and durable asset lifecycle still require explicit later contracts. Do not store ad hoc URLs in node properties as a substitute.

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
- Registration is host/editor-instance scoped; reject duplicate extension IDs and kinds deterministically. `LayoutComponentRegistry` is immutable and must never become a global mutable singleton.
- Renderer callbacks are synchronous paint-only functions. They receive a node, world-space bounds, selected state and scale; they must not perform I/O, mutate documents or retain the canvas.
- Dashboard charts reuse existing Tenun integration.
- Restaurant capacity, clearance, walls, doors and access routes belong to Restaurant spatial services, not generic geometry.

## Migration and validation

- Do not move/delete legacy builder trees until imports, routes, providers, persistence formats and downstream consumers are traced and characterization tests pass.
- Require real saved-layout exports and serializer comparisons before consumer migration; characterization fixtures are not production evidence.
- Run formatter, analyzer and tests in the owning package/workspace. Report checks not executed explicitly.
- M4-M17 tests are authored but must not be described as runtime-verified until run in the actual checkout.
- Validate layout_editor with Flutter tooling as well as both pure-Dart dependencies; report unavailable runtime checks explicitly.
- Validate both layout_core and layout_editor_core packages in the owning checkout, including path dependency resolution, formatting, analysis and tests.


## Flutter canvas package

- Reuse `alhambra_layout_editor` for Flutter editor surfaces; do not create a separate canvas implementation inside Restaurant, POS or Dashboard.
- Register extension-owned renderers through a per-editor `LayoutComponentRegistry`; never use a global mutable registry or universal component enum.
- Keep unknown component kinds visible and diagnosable; never coerce them into a different kind.
- Renderer builders receive the opaque `LayoutNode`; extension packages own interpretation of their namespaced properties.
- Canvas selection and gesture history are local UI state. Hosts must persist resulting documents and perform domain validation.
- The current canvas supports tap and Shift+tap multi-selection, atomic group movement, empty-space pan, pinch zoom, grid and smart alignment snapping, extension renderer dispatch, single-node corner resize, multi-selection group corner resize, six alignment commands, horizontal/vertical distribution, and a layer panel for visibility, locking and z-order, plus object rename, duplicate, delete, flat grouping and undo/redo. Arrange commands are available through a visible toolbar and Ctrl/Cmd+Shift keyboard shortcuts. Layer visibility/locking are editor metadata, not domain authorization; group transforms and arrange operations remain editor geometry only. Restaurant physical constraints remain domain-owned.
- Do not commit history or emit durable persistence writes per pointer frame; commit one completed gesture as one history operation.

## Asset preview integration (M14d)

- Resolve assets through host-injected LayoutAssetPreviewResolver; require an
  immutable asset ID/version and explicit rendition ID.
- Resolvers enforce tenant/workspace authorization and must never trust URLs
  or local paths embedded in LayoutNode properties.
- Keep preview provider caches bounded and version/rendition keyed. Invalidate
  on permission changes; clear on logout and tenant/workspace changes.
- Cache provider futures only; let Flutter ImageCache own decoded image
  lifecycle. Do not retain or manually dispose ui.Image objects in the shared
  editor cache.
- Keep LayoutNodePainter and CustomPainter synchronous and side-effect free.
  Never perform network/storage I/O or await asset resolution from a painter.
- Use LayoutAssetPreview in Flutter palettes/inspectors for loading/error
  states. Do not claim canvas image/background nodes until snapshot,
  invalidation, hit-testing, crop/rotation and lifecycle contracts exist.
