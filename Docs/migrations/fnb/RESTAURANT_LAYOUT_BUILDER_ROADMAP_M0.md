# Restaurant layout builder roadmap (M0)

**Status:** proposed delivery roadmap with M1 repository-audit findings recorded. Milestones distinguish verified shared-foundation work from planned Restaurant implementation.

## Product objective

Deliver a reusable 2D restaurant spatial-layout authoring and runtime
capability. A venue operator can configure multiple floors and multiple areas
per floor, customize furniture and backgrounds, publish a safe layout, and
allow customers/staff to interact with stable table/seat identities.

The first release prioritizes 2D authoring, custom assets, portability,
validation, publishing and customer/staff interaction. 3D and camera/AI are
later optional tracks.

## Current repository alignment (2026-12-15)

The shared layout foundation has already advanced on main through its own M0-M5 architecture/implementation documents. modules/tools/layout_core now exists with pure-Dart point/size/rectangle primitives and a legacy JSON preservation codec. The two legacy editor source trees are documented as 111/111 identical, while consumer/persistence retirement gates remain open.

The Restaurant-specific audit is recorded in [RESTAURANT_LAYOUT_BUILDER_AUDIT_M1.md](../../capabilities/fnb/RESTAURANT_LAYOUT_BUILDER_AUDIT_M1.md). It confirms that ky_restaurant currently has floor-zone operational summary models and demo data, not an editable geometric venue/floor/area/table/seat model. It also corrects the earlier assumption that ky_layout_builder is a verified Dashboard package: its public barrel remains template scaffolding.

Accordingly, M1 is a targeted Restaurant integration audit, not a reason to repeat shared Layout Builder M0-M5. The Restaurant Spatial Domain M0 contract-only spike is now added under `ky_restaurant/src/spatial`, backed by `alhambra_layout_core`; it is not an editor implementation. Do not create a third editor or migrate either duplicate editor source tree in this milestone.

## Delivery principles

1. Audit and reuse existing code before adding or moving packages.
2. Consolidate generic editing primitives, not unrelated domain semantics.
3. Preserve existing POS catalog and dashboard behavior during migration.
4. Keep restaurant spatial ownership in Restaurant; generic canvas/editor
   mechanics remain in the reusable foundation.
5. Make stable spatial IDs and versioned documents foundational so future
   3D/camera mapping does not require a domain rewrite.
6. Keep 3D and AI optional; neither blocks 2D.
7. Mobile first, then tablet, desktop and web; validate actual platform
   capabilities rather than assuming parity.

## Workstreams and milestones

### M0 — Documentation and architecture baseline

- Publish the architecture and this roadmap.
- Add agent rules for reuse, ownership, safe migration and scope boundaries.
- Record that the reported existing builder paths must be verified.
- No source-code movement or runtime behavior changes.

**Exit:** architecture, ownership, roadmap and audit gates are documented.

### M1 — Existing builder audit and reuse decision

- Locate `layout_builder`, `ky_layout_builder` and all related canvas,
  floor-plan, diagram and layout code by repository-wide search.
- Inspect manifests, public barrels, source, tests, examples and consumers.
- Trace routes, providers, persisted preferences/documents, generated code
  and import/export formats.
- Compare geometry, viewport, selection, transforms, layers, history,
  constraints, assets and responsive behavior.
- Produce a Keep / Canonicalize / Adapt / Migrate / Forward / Retire matrix.
- Write an ADR choosing shared primitives and separate domain contributions.

**Exit:** no implementation starts until owners, consumers and migration
compatibility are understood.

### M2 — Shared editor foundation contract

- Define document/session, viewport and coordinate-space contracts.
- Define geometry primitives, transforms, hit testing and spatial indexing.
- Define selection, manipulation, snapping, layers, grouping and history.
- Define asset-provider, renderer, property-editor and codec/import/export
  extension contracts.
- Keep persistence and host services injected; no restaurant domain imports.

**Exit:** contracts have focused unit tests and do not break existing editors.

### M3 — 2D geometry and interaction engine

- Implement or adapt canonical real-world units and world/canvas/screen
  transforms.
- Add core shape types and manipulation operations.
- Add selection, multi-selection, snapping, grouping, alignment and undo/redo.
- Add viewport culling, cached paths and scalable hit testing.
- Add touch-first interaction and desktop pointer/keyboard affordances.

**Exit:** geometry and interaction tests cover transformations, edge cases,
precision and large-document behavior.

### M4 — Asset library and custom assets

- Define versioned asset metadata and asset-instance references.
- Add primitive shape and restaurant furniture catalogs.
- Add custom shape drawing and composite/group assets.
- Add PNG/JPEG/WebP and safe SVG import paths.
- Add thumbnails, previews, variants, dimensions, provenance and licensing.
- Add workspace/personal/system library boundaries.

**Exit:** assets can be created, reused, edited and resolved without embedding
unbounded binary data in the spatial document.

### M5 — Backgrounds and reference plans

- Add solid, gradient, pattern and texture backgrounds.
- Add uploaded/imported image references and opacity/crop/scale/rotation.
- Add image calibration from a known measurement.
- Add lock/hide and export inclusion controls.

**Exit:** background editing is independent of semantic floor/table objects.

### M6 — Versioned import/export

- Add native JSON schema and golden fixtures.
- Add ZIP project packaging with manifest, assets, provenance and previews.
- Add validation, checksums, migration, size limits and safe path handling.
- Add SVG and PNG/WebP export; add PDF behavior where justified.
- Explicitly exclude customer, reservation, payment and camera data by default.

**Exit:** round-trip import/export preserves geometry, IDs, assets and unknown
optional fields; malformed or unsafe packages are rejected.

### M7 — Restaurant venue/floor/area model

- Define venue, floor, area, connections and spatial-object identity.
- Support multiple floors and multiple areas on each floor.
- Add per-floor/area dimensions, background, layers and object collections.
- Add templates and duplicate/copy flows.
- Define area membership and cross-floor connections.

**Exit:** domain model is independent of canvas widgets and has versioned
serialization tests.

### M8 — Restaurant component catalog and property editing

- Add tables, seats, booths, counters, service stations, walls, doors,
  windows, stairs, elevators and facilities.
- Separate visual geometry from semantic type and operational identity.
- Add capacity, accessibility, dimensions, rotation and custom properties.
- Support reusable asset templates and placed instances.

**Exit:** all placed operational objects have stable IDs and validated
semantic properties.

### M9 — Validation, draft and publishing

- Add bounds, overlap, dimensions, capacity, access and asset-reference
  validation.
- Make policy-sensitive rules configurable and explain validation findings.
- Add draft/published immutable revisions and audit metadata.
- Add safe reconciliation for table/seat move, split, merge and retirement.
- Protect active/future reservation references.

**Exit:** publish cannot silently invalidate operational references.

### M10 — Customer-facing table/seat selection

- Provide floor/area browsing and accessible selection.
- Filter by date, time, party size, capacity and service preferences.
- Support whole-table, individual-seat and compatible combined-table modes.
- Add expiring holds, atomic allocation, idempotent confirmation and release.
- Handle concurrency, stale availability and reservation conflicts.

**Exit:** host/server remains authoritative; concurrent selection tests prove
that capacity cannot be double-booked.

### M11 — Staff floor monitor and realtime projection

- Add floor/area overview with reservation and occupancy overlays.
- Add order/kitchen, cleaning, waitlist and service-attention overlays.
- Define realtime event identity, sequence/revision and resynchronization.
- Distinguish confirmed, stale, unknown and estimated information.
- Keep reservation, occupancy, order, payment and cleaning lifecycles separate.

**Exit:** projection recovers from reconnect, duplicate and out-of-order events
without becoming an alternative write-side authority.

### M12 — Operational analytics and digital twin foundations

- Add occupancy/utilization history and heatmap projections.
- Add configurable service and wait-time indicators.
- Add event correlation and explainable data provenance.
- Add read-only spatial APIs for other host-selected consumers.

**Exit:** analytics are derived, tenant-scoped and do not mutate source domains.

### M13 — Optional spatial vision and AI spike

- Evaluate camera source adapters and edge/cloud inference deployment.
- Define camera registry, calibration and camera-to-world mapping.
- Prototype approximate occupancy/queue/congestion observations.
- Add confidence, expiry, model version and operator review.
- Define privacy, retention, access, audit and disable controls before pilot.

**Exit:** no facial recognition, biometric identification, emotion inference
or persistent person tracking in the initial scope; AI observations remain
non-authoritative.

### M14 — Optional 3D representation and viewer

- Define 3D transform/elevation/material contracts.
- Evaluate Flutter rendering options with mobile/web/desktop performance tests.
- Add 2D-to-3D extrusion and optional furniture model support.
- Add walkthrough and perspective/orthographic viewer.
- Reuse the same venue/floor/area/table/seat IDs and live projections.

**Exit:** 3D is a renderer over the canonical spatial domain, not a fork.

## Dependency map

```text
M0 Documentation
  -> M1 Existing-code audit
    -> M2 Shared editor contracts
      -> M3 2D geometry
        -> M4 Assets
        -> M5 Backgrounds
        -> M6 Import/export
          -> M7 Venue/floor/area
            -> M8 Restaurant catalog
              -> M9 Validation/publishing
                -> M10 Customer selection
                -> M11 Staff realtime floor
                  -> M12 Digital twin/analytics

M7-M12 stable spatial IDs and coordinates
  -> M13 Optional vision/AI
  -> M14 Optional 3D
```

M4-M6 can progress alongside M3 once M2 contracts are agreed. M7 domain
modeling may be designed in parallel with M3, but must not couple the
restaurant domain to editor internals.

## Release slicing

### First usable 2D authoring release

M0-M9, with scope adjusted by M1 audit findings. Includes multi-floor/area
authoring, tables/seats/furniture, custom assets, backgrounds, import/export,
validation and publishing.

### Interactive restaurant release

M10-M11. Adds customer selection, allocation/holds and staff floor monitoring.

### Advanced spatial platform

M12 plus optional M13 and M14. Analytics, AI observations and 3D viewer are
separate opt-in capabilities.

## Cross-cutting acceptance gates

- Mobile-first UX; tablet and desktop/web are validated independently.
- Tenant/workspace scope and host authorization are enforced at integration
  boundaries.
- Geometry and serialization have deterministic unit/golden tests.
- Import pipeline rejects unsafe or oversized content.
- No data migration or old-editor retirement without consumer and fixture
  evidence.
- Realtime projections handle duplicate, stale and out-of-order events.
- AI is non-authoritative and privacy-reviewed.
- Performance targets are measured on representative low/mid-tier devices.
- Documentation distinguishes planned, implemented and verified behavior.

## Initial implementation handoff

The shared Layout Builder M0-M5 work is already present on main. The next Restaurant milestone is **Restaurant Spatial Domain M0 / contract-only spike** per the M1 audit. In parallel, the shared editor track must still complete its full local consumer/persistence graph and compatibility fixtures before any legacy source retirement. Do not repeat shared-core work or start an editor rewrite from this Restaurant roadmap.


## Restaurant Spatial Domain M0 status

The first additive contract slice defines venue/floor/area, table/seat identity, placed spatial objects, revision metadata, validation and strict schema-v1 JSON encoding. Restaurant spatial coordinates are millimetres; canvas and screen conversion belongs in the editor adapter. The existing service-zone read model remains unchanged and can be linked explicitly through `RestaurantArea.serviceZoneId`.

M0 is intentionally incomplete: no persistence adapter, editor UI, floor-bound containment, asset registry, import/export package, reservation allocation, live operational overlay or 3D/AI implementation. Treat the contract as provisional until package CI and review pass.


## Updated integration sequence after shared Layout Core M7

The shared core now provides immutable in-memory `LayoutDocument`,
`LayoutNode` and `LayoutDocumentHistory` contracts. Restaurant's first
adapter milestone connects one area at a time without depending on the legacy
POS editor:

- **Restaurant Adapter M1:** map Restaurant area placements to/from shared
  editor nodes; preserve table IDs as domain references; keep geometry in
  millimetres; reject unknown kinds and invalid bindings.
- **Restaurant Editor M2:** implement a real shared Flutter editor shell and
  extension registry in the shared tooling package. The current
  `ky_layout_builder` public barrel is still scaffold-only; do not treat its
  nested POS editor source as a public extension API.
- **Restaurant Catalog M3:** add Restaurant-owned component definitions,
  inspectors and renderers for tables, seats, walls, doors, windows, furniture,
  counters and service stations.
- **Restaurant Geometry M4:** add area/floor transforms, bounds and
  containment, snapping, selection, rotation, grouping and editor-local
  undo/redo integration.
- **Assets & Backgrounds M5:** add reusable asset metadata, custom shapes,
  image/background references and calibration.
- **Portability M6:** add safe native JSON/ZIP import/export, validation,
  migrations, checksums and raster/vector export.
- **Draft & Publish M7:** add host-backed draft persistence, immutable
  published revisions, audit and reservation-safe table identity
  reconciliation.
- **Runtime M8+:** customer table/seat selection and atomic holds, operational
  overlays, then optional 3D and camera/AI observations.

The adapter's reverse conversion returns area placements only. It does not
save or publish; the host remains responsible for persistence, concurrency,
authorization and durable revision assignment.


## Verified implementation status and revised sequence (2026-12-15)

The original M0-M14 workstream numbering above is the product-level roadmap.
The following implementation sequence records the concrete shared-editor
integration milestones and supersedes the older M2-M8 integration bullets above
where they describe a second editor shell or repeat work already delivered.

- **Restaurant Spatial Domain M0 — implemented:** venue/floor/area, table/seat,
  spatial-object and revision contracts; strict schema-v1 codec and validation.
- **Restaurant Adapter M1 — implemented:** area-scoped projection to/from
  `LayoutDocument`; canonical table identity is carried separately from
  editor node identity.
- **Shared Layout Editor M9 — implemented on the shared tooling track:**
  optional Flutter canvas with viewport, selection and basic editing
  interactions.
- **Shared Extension Registry M10 — merged (PR #495):** immutable,
  editor-instance-scoped renderer registry with generic fallback rendering.
- **Restaurant Editor Extension M11 — merged (PR #507):** Restaurant-owned
  renderers for current spatial kinds, table/seat visualization and a
  millimetre-aware wrapper over the shared canvas. It is awaiting CI/review;
  tests are authored but not yet locally executed.

Next implementation milestones:

- **Restaurant Palette M12 — merged (PR #514):** extension-owned component catalog/palette, placement tools and safe creation of semantic table references.
- **Restaurant Inspector & Commands M13a — contract documented:** typed property/patch/command ownership, table identity safeguards, layered validation and undo boundaries are defined in [RESTAURANT_LAYOUT_INSPECTOR_COMMANDS_M13.md](../../capabilities/fnb/RESTAURANT_LAYOUT_INSPECTOR_COMMANDS_M13.md).
- **Restaurant Inspector M13b — implemented in draft PR:** geometry inspector UI with finite/positive validation, typed geometry patches and read-only canonical table details. Tests are authored, not yet run.
- **Restaurant Semantic Commands M13c — implemented in PR:** immutable revision-checked table/seat commands, guarded seat reconciliation/deletion, semantic duplication with fresh identities, safe placement detachment and instance-local idempotent replay. Host persistence, authorization and durable reservation checks remain outstanding.
- **Restaurant Spatial Validation M13d — implemented in draft PR:** stable findings, severity and publish-advisory report; containment, overlap, table/seat consistency and opt-in physical-policy screening. Host/server publish revalidation and CI remain outstanding.\n- **M13e — implemented in draft PR:** Restaurant composition reuses the shared editor's alignment, distribution, multi-selection, group resize, snapping, keyboard shortcuts and canvas semantics. Restaurant integration tests cover semantic exposure and millimetre-preserving arrange behavior. Full object-level screen-reader navigation and assistive-technology audits remain open.
- **Assets & Backgrounds M14:** custom shapes, reusable furniture assets,
  image/background references, calibration and provenance.
- **Portability M15:** versioned JSON/ZIP import/export, validation,
  migrations, checksums and safe raster/vector export.
- **Draft & Publish M16:** host-backed persistence, immutable revisions,
  audit and explicit table/seat identity reconciliation.
- **Runtime M17+:** customer table/seat allocation, operational overlays,
  realtime staff monitoring, then optional 3D and camera/AI observations.

Do not treat M11 as a complete authoring product: palette, inspector, commands,
asset lifecycle, persistence and publishing remain separate acceptance gates.
\n\n## Restaurant Spatial Validation M13d\n\nThe Restaurant validator is a pure-Dart, non-mutating report generator. It checks area/floor and object/area containment, rotated AABB overlap, duplicate table codes, seat labels, optional table-size policy, door approach obstruction and pairwise aisle-gap screening. Host policy supplies physical dimensions in millimetres. Rotated AABB and aisle/door checks are approximations, not regulatory accessibility certification. Publish must revalidate the exact revision server-side.\n

## Restaurant accessible editing and arrangement M13e

The shared editor already owns arrangement and interaction mechanics; the
Restaurant wrapper contributes no duplicate engine. The Restaurant integration
test verifies the canvas semantic description and a shared alignment command
while preserving millimetre geometry. See
[RESTAURANT_LAYOUT_ACCESSIBLE_ARRANGEMENT_M13E.md](../../capabilities/fnb/RESTAURANT_LAYOUT_ACCESSIBLE_ARRANGEMENT_M13E.md).


### M14 — Shared asset library

- **M14a — implemented in draft PR:** adds a pure-Dart versioned asset
  reference/metadata contract and strict JSON codec to `alhambra_layout_core`.
  Covers ownership scope, MIME type, byte length, SHA-256, dimensions,
  variants, license and provenance. No binary storage or Flutter upload UI.
- **M14b — next:** define shape/furniture catalog definitions and reusable
  component templates on top of this contract.
- **M14c — planned:** safe image/vector ingestion and preview pipeline.
- **M14d — planned:** independent floor background and calibration model.
- **M14e — planned:** host asset repository lifecycle, import/export packaging,
  missing-reference and retention behavior.

M14a deliberately does not migrate existing Restaurant `assetId` fields or
legacy POS/Dashboard serializers. That compatibility work needs consumer and
persisted-document evidence first.


### M14b — Shape and furniture catalog

- **Implemented in draft PR:** adds normalized, platform-neutral vector path
  contracts and composite shape parts to `alhambra_layout_core`.
- Adds a Restaurant-owned starter furniture catalog with stable versioned
  template IDs and dimensions in millimetres: chair, armchair, sofa, booth,
  counter, bar, service station, storage cabinet, room divider and planter.
- Adds validation tests for normalized path commands, composite bounds,
  stable references and positive preset dimensions.
- No canvas renderer, user-authored shape editor, binary asset storage or
  persistence integration is claimed. Catalog presets remain visual-only and
  do not create operational table/seat records.

## M14 asset foundation progress

- **M14a:** versioned, platform-neutral asset identity and metadata contract
  (asset reference, ownership scope, provenance, license and variants).
- **M14b:** normalized vector path/composite-shape contracts and Restaurant
  furniture presets. Presets remain visual-only.
- **M14c:** trusted image/vector inspection policy for PNG/JPEG/WebP and
  sanitized SVG, bounded raster/SVG resource limits, and standard preview
  rendition specs. Actual decoding, SVG sanitization, scanning, storage and
  authorization remain host responsibilities. Async image rendering in the
  canvas is intentionally deferred.

M14a → M14b → M14c are stacked dependencies. Merge in order and retarget each
successor to main only after its predecessor lands. The current M14c contract
does not change Restaurant spatial schema v1 or legacy POS/Dashboard formats.

### M14d — Host-resolved preview presentation

- Add Flutter preview widget for asset palettes and inspector surfaces.
- Resolve exact immutable asset versions and rendition IDs through a
  host-injected, authorization-aware resolver.
- Add bounded provider-future LRU cache with version/variant keys, explicit
  invalidation and session/workspace clearing.
- Provide loading, unavailable/error and image states with responsive sizing.
- Keep CustomPainter synchronous; canvas image/background nodes remain a
  follow-up requiring pre-resolved snapshots, hit-testing and lifecycle design.

**Exit:** widget/cache tests cover version isolation, deduplication, failure,
invalidation and bounded eviction. Actual canvas image nodes and background
layers are not part of M14d.


### M14e — Image placement and canvas background contracts

- **Implemented in this branch:** pure-Dart immutable asset ID/version references,
  normalized crop, fit, opacity, rotation, horizontal/vertical flips and export
  inclusion for placed images.
- Adds solid, linear-gradient, grid/dot/diagonal-pattern and image background
  variants with strict validation and JSON round-trip codec.
- Keeps image placement in extension-owned node properties and backgrounds in
  a host-owned document/floor extension envelope; canonical document schema v1
  and legacy POS/Dashboard formats are unchanged.
- Canvas painting remains synchronous. Actual canvas image/background renderers,
  crop handles, image decoding, calibration and host storage are deferred.

**Exit:** focused pure-Dart tests cover round trips and invalid values. CI must
run formatting, analysis and tests before merge; no local SDK execution is
claimed.


### M14f — Synchronous canvas image rendering

**Implementation branch:** `feat/layout-resolved-image-rendering-m14f`

- Add immutable exact-asset-version decoded-image snapshots in the optional
  Flutter editor package. The host retains decoded-image ownership and
  lifecycle responsibility.
- Add a namespaced `layout.image` renderer with normalized crop, fit, opacity,
  rotation and flips; unresolved or malformed assets display a placeholder.
- Add synchronous solid, gradient, grid/dot/diagonal and image background
  painting to the shared canvas through optional inputs.
- Preserve the existing renderer callback contract and keep I/O/decode outside
  `CustomPainter`.
- Host remains responsible for authorization, exact-version resolution,
  invalidation, disposal, persistence envelope and portable export indexing.

**Exit:** tests cover immutable exact-version lookup, renderer registration,
placeholder behavior and background paint paths; Flutter format/analyze/test
must pass in CI before merge. This milestone does not implement upload/storage,
asset library UI, crop handles, camera monitoring or 3D.


### M14g — Shared image and background inspectors

**Implementation branch:** `feat/layout-image-inspector-m14g`

- Add callback-driven shared Flutter inspectors for placed image and canvas
  background presentation contracts.
- Expose image fit, normalized crop, opacity, rotation, flips and export
  inclusion; preserve immutable asset ID/version identity.
- Expose background kind, solid ARGB color, gradient angle, pattern and
  spacing, image fit/opacity and export inclusion.
- Keep asset picking and gradient-stop editing host-composed; no duplicate
  Restaurant/POS/Dashboard inspector implementations.
- Keep document/floor persistence and undo boundaries in the host; widgets
  only emit validated immutable values.
- Add widget tests for immutable patches, background-kind changes and disabled
  controls. Support compact mobile sheets and wider persistent inspector panes.

**Deferred:** interactive on-canvas crop handles, asset selection, full gradient
stop editing, persistence/history integration and calibration. Require Flutter
format/analyze/test CI evidence before merge.


### M14h — Interactive image crop editing

- **Implemented in draft PR:** shared Flutter `LayoutImageCropEditor` for
  selected image placements, with an optional host-resolved preview widget.
- Supports free crop, 1:1, 4:3 and 16:9 aspect presets, corner handles and
  repositioning the crop window. Preset calculations account for source image
  aspect ratio while crop coordinates remain normalized to the source.
- Emits transient preview values while dragging and one committed crop value
  at gesture completion. The host owns the single document/history update.
- Reuses the existing editor ecosystem; it does not add another canvas,
  viewport, image resolver or persistent storage path.
- Widget tests cover aspect-ratio conversion and disabled interaction.
- Flutter formatting, analysis and widget tests remain unverified until run
  in CI or a Flutter-enabled checkout.

**Deferred:** crop rotation handles, keyboard-only crop manipulation,
image calibration against known physical dimensions, and end-to-end integration
with a selected image node's host transaction. Calibration must remain separate
from Restaurant floor scale and world geometry.


### M14i — Image calibration and precision transforms

- Adds pure-Dart `LayoutImageCalibration`: two normalized source-image
  reference points, known physical separation (mm), and trusted source pixel
  dimensions for the exact immutable asset rendition.
- Derives mm/source-pixel and converts pixel distances to/from physical mm.
- Adds optional calibration metadata to `LayoutImagePlacement`; legacy
  placement JSON without the calibration field remains compatible.
- Adds Flutter calibration and physical-size inspectors plus a high-precision
  rotation input. Host callbacks own mapping to selected-node geometry and
  grouping each completed edit into one history operation.
- Calibration is independent of crop viewport, editor zoom, node bounds and
  Restaurant floor scale. Asset-version changes require reinspection and
  recalibration/invalidation.
- Tests cover horizontal/diagonal scale conversion, JSON compatibility,
  invalid reference points, calibration inspector updates and physical size.
- Flutter formatting, analysis and tests remain unverified until run in CI or
  a Flutter-enabled checkout.

**Deferred:** visual two-point marker placement directly on the crop/image
preview, aspect-ratio-locked physical resize, rotation handle on-canvas,
selected-node geometry transaction wiring, and explicit source-rendition
calibration invalidation hooks.


### M14j — Visual image calibration markers

- Adds a shared LayoutImageCalibrationEditor with draggable A/B markers, a measurement line and live source-pixel/mm scale readout.
- The host supplies the full uncropped preview and trusted source dimensions for the exact immutable asset rendition. Coordinates remain normalized to original source-image space, independent of crop and editor viewport.
- Emits transient valid previews during drag and one committed value when the gesture ends. The host owns the atomic selected-node document/history update, exact-version validation and invalidation.
- Adds widget tests for normalized drag conversion, single-commit behavior, disabled interaction and invalid source dimensions.
- Removes a duplicate crop-editor barrel export while exposing the new widget.
- No second canvas/gesture engine, image loading, persistence, physical-size resize, rotation handle or Restaurant floor-scale mutation is introduced.

**Validation:** tests are authored but not run locally; Flutter format, analyze and widget tests remain unverified until CI or a Flutter-enabled checkout.


### M14k — Calibrated physical image sizing

- Adds a pure-Dart computed physical-dimensions value derived from calibrated
  mm/source-pixel scale and trusted full-source pixel dimensions.
- Extends the shared physical-size inspector with aspect-ratio locking,
  calibrated source ratio, and a one-action "Use calibrated source size".
- Keeps unlocked width/height edits independent and emits complete millimetre
  dimensions for one host-owned geometry/history transaction.
- Defines crop semantics explicitly: crop changes visible content, not the
  physical dimensions of the original source rendition.
- Adds pure-Dart and widget tests for physical conversion, locked/unlocked
  resizing and calibrated-size application.
- Host must invalidate/recalibrate when immutable asset version changes.
  Restaurant floor scale and persistent document schema remain unchanged.

**Validation:** tests authored but not run locally; Flutter format, analyze and
tests remain unverified until CI or a Flutter-enabled checkout.

### M14l — Shared rotation handle and precision transforms

- Adds a reusable host-positioned `LayoutRotationHandle` in the shared Flutter
  editor package; it reuses the existing selection overlay and gesture
  lifecycle rather than creating a second canvas or transform engine.
- Adds center-relative pointer-angle calculation, normalized [0, 360) angles,
  shortest signed wraparound deltas, configurable angular snap increments and
  snap thresholds.
- Pointer movement is transient preview; pointer-up emits one committed angle.
  Semantic increase/decrease actions provide accessible 1-degree adjustments.
- Host owns selection/revision validation, mapping to node or extension-owned
  rotation properties, document mutation and one undo/history operation.
- No generic persisted rotation field or canonical document schema change is
  introduced in this slice.
- Tests cover angle normalization, wraparound, snapping, pointer math,
  preview/commit lifecycle and semantic adjustment.

**Validation:** tests are authored but not run locally; Flutter format, analyze
and widget tests remain unverified until CI or a Flutter-enabled checkout.

### M14m — Canvas-integrated rotation transaction

- **Implemented in stacked draft PR:** integrates the rotation affordance into
  `LayoutEditorCanvas` selection overlay and existing scale gesture recognizer.
- Rotation is hit-tested in screen coordinates and calculated around the
  selected bounds center. The same interaction supports single and
  multi-selection without a nested competing gesture recognizer.
- Adds immutable `LayoutRotationChange` callback payloads with selected editor
  IDs, base document revision, start/end angles and shortest signed delta.
- Pointer movement emits transient previews; pointer-up emits one commit.
  Semantic increase/decrease actions provide 1-degree precision commits.
- Host owns revision validation, extension-specific transform persistence and
  one history transaction. The canvas does not mutate opaque extension
  properties or change canonical/Restaurant schemas.
- Mixed-angle multi-selection policy remains host-defined.

**Validation:** tests are authored but not run locally; Flutter format, analyze
and widget tests remain unverified until CI or a Flutter-enabled checkout.

### M14n — Generic transform persistence and history

- Adds immutable `LayoutTransform` to shared core with rotation degrees and a
  normalized pivot; position and size remain in `LayoutNode.geometry`.
- Adds `LayoutNode.transform` and validates finite angles and pivot coordinates.
- Extends canonical schema v1 additively with an optional node `transform`
  object. Old v1 documents without it decode to zero rotation and centered
  pivot; default transforms are omitted on encode.
- Adds `LayoutDocument.transformNodes` for atomic multi-node geometry and
  transform patches, plus `LayoutDocumentHistory.commitTransforms` for one
  undo/redo step across the entire selection.
- Shared canvas paints persisted rotation and inverse-transforms pointer hit
  testing; transient preview rotation is rendered without document mutation.
- Hosts validate selection/base revision and map committed rotation deltas to
  node transforms in one history operation. Extension-owned image metadata is
  preserved.
- Does not introduce 3D transforms, alter Restaurant floor scale, or replace
  image physical calibration.

**Validation:** pure-Dart tests authored for transform validation, schema
compatibility, atomic multi-node changes and undo/redo. Tests and format/analyze
remain unverified locally; CI is required before merge.

### M14o — Rotation-aware selection and group geometry

- Adds computed world-space `LayoutNode.transformedCorners` and
  `LayoutNode.visualBounds`; canonical local geometry remains unchanged.
- Selection bounds and outlines now reflect rotated geometry. Single-node
  resize handles follow the rotated corners and pointer deltas are converted
  into local axes.
- Group resize, align, distribute and smart alignment snapping use visual
  bounds and preserve each node's rotation.
- Adds `LayoutDocument.rotateNodes` for shared-pivot group rotation and
  `LayoutDocumentHistory.commitRotation` for one atomic undo/redo step.
- Default group pivot is the selected visual-bounds center; hosts can supply
  an explicit world-space pivot. Each node's normalized local pivot is kept.
- Tests cover rotated visual bounds, group rotation, selection bounds,
  alignment, group resize transform preservation and rotated canvas hit tests.

**Validation:** tests are authored but not run locally. Dart/Flutter format,
analysis, pure-Dart tests and widget tests require CI or a Flutter-enabled
checkout before merge.


### M15a — ZIP import expanded-size accounting correction

- Reuse the existing `LayoutPortablePackage` and
  `LayoutZipArchiveCodec`; do not create a second package or archive model.
- Count the decoded JSON index plus each binary asset entry exactly once in
  the reported expanded-byte total.
- Verify every materialized asset content length against its ZIP entry's
  declared size before accepting it.
- Define the configured expanded-size limit as inclusive and add an exact
  boundary regression test.
- Preserve the existing CRC, manifest membership, asset byte-length and
  host-provided SHA-256 validation.
- Keep the known limitation explicit: the current archive library decodes
  into memory before aggregate expanded-size checks. This milestone does not
  claim streaming or pre-allocation decompression-bomb protection.

**Exit:** the archive codec package tests cover exact-boundary acceptance,
over-limit rejection, round-trip, unexpected entries and digest mismatch;
CI must run Dart format, analyze and tests before merge.


### M15b — ZIP central-directory preflight

- Parse ZIP32 end-of-central-directory and central-directory metadata before
  invoking the existing archive decoder.
- Reject ZIP64 and multi-disk archives until checked 64-bit support and
  dedicated fixtures exist.
- Enforce declared entry count, index/asset size, aggregate expanded bytes and
  configurable compression ratio before inflation.
- Validate local-header references, names, flags, compression methods, bounds
  and non-overlapping compressed-data ranges.
- Preserve the M20 package index and portable package API.
- Accepted entries are still materialized by the existing in-memory decoder.

**Exit:** fixtures cover normal stored/deflated archives, truncation, duplicates,
oversized declarations, ratio limits, invalid local headers and overlap; CI
must run format, analysis and tests.


### M15c — Streaming portable ZIP import design gate

- **Architecture spike documented:** `Docs/capabilities/tools/LAYOUT_ARCHIVE_STREAMING_IMPORT_M15C.md` records the verified `archive: ^4.7.1` stream APIs and the design boundary for incremental import.
- Preserve the M20 portable package envelope and current in-memory `decode(List<int>)` API for compatibility.
- Add a separate streaming path using a bounded seekable source, M15b central-directory preflight, per-entry streaming decompression and a host-provided staging sink.
- Stream the index first, validate the existing manifest, then stream each exact asset entry into staging. Compute SHA-256 incrementally and verify exact length/digest before marking each staged asset verified.
- Do not use `ArchiveFile.content`, build an all-assets byte map, or expose partially verified content.
- Define cancellation, backpressure, source/sink ownership and cleanup for truncation, CRC/digest mismatch, quota failure and sink errors.
- Keep staging separate from activation; host owns tenant authorization, malware/signature inspection, conflicts, transactions, audit and activation.

**Exit:** implementation proves bounded peak buffering independent of total expanded package size; tests cover preflight, CRC/digest/length failures, exact limits, cancellation, sink failure and cleanup. Web and file-backed source adapters are validated separately. No streaming-safety claim until Dart format, analysis and package tests pass in CI.


### M15d — Seekable archive source and ZIP preflight

- Added caller-owned `LayoutArchiveRandomAccessSource` and in-memory implementation.
- Added `LayoutZipArchiveCodec.preflightSource`; compressed-size policy is checked before source reads.
- Refactored ZIP32 EOCD, central-directory and local-header checks to bounded range reads. EOCD search reads no more than the final 65,557-byte comment window.
- Preserved M15b validation and the existing in-memory `decode(List<int>)` compatibility API.
- Added tests for non-memory source preflight, source ownership and pre-read compressed-size rejection.

**Boundary:** this is a preflight/source milestone, not end-to-end streaming import. The decoder still materializes package assets. Next: adapt a seekable source to `archive: ^4.7.1` streaming decode without bypassing preflight, then add verified bounded staging and incremental digesting. Dart format/analyze/tests remain CI gates and have not been run locally.


## M15e — Bounded synchronous ZIP staging decision

The pinned `archive: ^4.7.1` API can write decompressed `ArchiveFile` content directly to an `OutputStream`, but its output contract is synchronous. M15e therefore gates the first extraction implementation to bounded synchronous sinks that run off the UI isolate. It does not claim asynchronous backpressure or a complete streaming importer.

The implementation must preserve exact-source M15d preflight, decode with CRC/error verification, hold only the bounded package index in memory, stream manifest assets through a fixed-buffer output adapter, enforce per-chunk/per-asset/aggregate quotas, hash incrementally, and expose an asset only after length and SHA-256 verification. Any failure rolls back the entire staging session. Keep `decode(List<int>)` unchanged.

Do not use this synchronous API for Future-based browser/cloud storage. An async sink requires a separately reviewed async decompression adapter. See [M15e bounded synchronous staging](../../capabilities/tools/LAYOUT_ARCHIVE_SYNC_STAGING_M15E.md).


## M15f — Seekable archive decoder input

Add `LayoutArchiveInputStream`, a pure-Dart adapter from the caller-owned M15d random-access source to `archive: ^4.7.1` `InputStream`. It provides bounded seek/read/subset behavior without copying the compressed archive and preserves source ownership. The host must preflight the exact immutable source before decoding. This is not yet bounded decompressed-asset staging; output sinks, incremental SHA-256, CRC verification and rollback remain gated follow-up work.
