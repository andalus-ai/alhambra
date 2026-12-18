# Restaurant layout builder repository audit M1

**Status:** targeted repository audit completed; Restaurant Spatial Domain M0 contract-only implementation is now proposed in the companion PR changes.
**Snapshot:** main, 2026-12-15.
**Related shared work:** Layout Builder foundation audit M0 through implementation M5.

## 1. Executive decision

Use the existing modules/tools/layout_core package as the canonical shared-core candidate. Continue the shared layout work already documented in LAYOUT_BUILDER_FOUNDATION_AUDIT_M0, LAYOUT_BUILDER_CONTRACTS_M1, LAYOUT_BUILDER_CONSUMER_AUDIT_M2, LAYOUT_BUILDER_ARCHITECTURE_M3, LAYOUT_BUILDER_IMPLEMENTATION_M4 and LAYOUT_BUILDER_IMPLEMENTATION_M5.

Do not create another generic editor, another shared core, or a restaurant-specific canvas engine.

The Restaurant extension does not yet exist as a verified spatial-layout implementation. Current restaurant floor data is operational summary/presentation data (zones, table counts, occupancy, covers, waitlist and ticket duration), not an editable geometric floor plan with stable physical table/seat instances.

The next safe step is an additive Restaurant spatial-domain contract and characterization tests, after shared core API and migration boundaries are agreed. No old editor source tree should be removed as part of this Restaurant work.

## 2. Verified repository inventory

| Path | Observed contents | Disposition |
|---|---|---|
| modules/tools/layout_core | Pure-Dart alhambra_layout_core; point, size, rectangle and legacy JSON preservation codec | Canonical shared-core candidate |
| modules/tools/layout_builder | Source-only legacy editor tree; no package manifest at this root | Legacy source location; not a standalone package |
| modules/tools/ky_layout_builder | Flutter package scaffold containing a second copy of editor source | Not a verified Dashboard package/API |
| modules/fnb/ky_restaurant | Restaurant workspace, floor-panel, reservation and operational presentation models | Restaurant capability candidate |
| modules/fnb/restaurant | Additional path exists | Relationship with ky_restaurant needs ownership trace |
| modules/dashboard/ky_dashboard | Dashboard UI package with responsive dashboard presentation | No proven visual-editor consumer |
| alhambra/lib/layouts/dashboard_layout.dart | Responsive application-shell layout | Shell composition, not physical floor-plan editor |
| modules/commerce/dashboard | Commerce dashboard/presentation models | No proven visual-editor consumer |

### Important correction

The assumption that ky_layout_builder is the Dashboard builder is not supported by its inspected public package boundary. Its public barrel exports only the generated Calculator example; nested builder source is duplicated and not exposed through that barrel. Dashboard has other layout/presentation concepts, but no editable-dashboard consumer of this package was established in this targeted audit.

## 3. Shared foundation status

The existing alhambra_layout_core package currently exports LayoutPoint, LayoutSize, LayoutRect and LegacyLayoutDocument/LegacyLayoutCodec.

The geometry primitives are platform-neutral. The codec preserves raw legacy JSON structure, including unknown fields and component type keys. This is a useful safe foundation, but not yet a complete spatial engine or editor contract.

Not yet evidenced in the inspected core API:
- Canonical physical-world units and explicit coordinate-space metadata.
- Rotation, polygons, paths, walls, doors, arcs and geometry collections.
- Transform matrices, hit testing, snapping, collision and spatial indexing.
- Layers, groups, selection, undo/redo and editor interaction APIs.
- Asset registry, custom assets, backgrounds, image calibration and ZIP packaging.
- Extension renderer/property-editor registration.
- Restaurant venue/floor/area/table/seat schema.

Do not assume these capabilities exist merely because they appear in target architecture documents.

## 4. Existing editor findings relevant to Restaurant

The shared M2 audit records a full 111/111 identical Git-blob comparison between modules/tools/layout_builder and modules/tools/ky_layout_builder/lib/layout_builder. This confirms duplicated tracked source at that snapshot. It does not establish safe deletion, canonical consumer routing or persisted-data compatibility.

The inspected legacy ComponentData combines Flutter Offset/Size/Rect geometry, Flutter presentation style, a closed POS-oriented ComponentType enum, properties, responsive overrides and constraints. The current ComponentRenderer reads a Riverpod data-binding provider and switches over POS component kinds. It is not a neutral spatial renderer and must not gain restaurant table/seat cases.

LayoutState also mixes design document data with editor session state such as selection, clipboard, collaborators and visibility snapshots. Restaurant persistence must not copy this aggregate as its domain model.

Both duplicated shared_builder_adapter.dart files import package:ky_builder_shared/ky_builder_shared.dart. That package is not declared in the inspected ky_layout_builder manifest or present as a package path in the repository tree at this snapshot. The adapter maps unsupported flexFlow to freeform and resolves shared kind keys through the POS ComponentType catalog, whose unknown-key fallback is customButton. This is lossy and unsuitable as a multi-domain extension boundary.

Do not add a guessed dependency or use this adapter as the Restaurant integration API.

## 5. Existing Restaurant floor capability

The inspected ky_restaurant source contains:
- RestaurantServiceZone with ID, name, section, occupied table count, total table count, covers, waitlist, ticket minutes and status.
- RestaurantFloorPanelData to filter zones and derive floor-panel summaries.
- Demo zones such as Main Floor, Terrace, Private Room and Bar Counter.
- Reservation seating advisor/queue and floor-panel presentation code in the broader package tree.

These are useful operational concepts and should be preserved as read-model/operational inputs. They do not provide:
- Venue/floor/area hierarchy with dimensions and coordinate systems.
- Editable wall, door, window, furniture and table geometry.
- Individual stable table and seat entity identities in a published spatial plan.
- Custom asset/background references.
- Geometric validation or import/export.
- Atomic customer table/seat holds tied to a published layout revision.

Do not replace the existing zone model. Add spatial entities alongside it and define an explicit mapping from spatial areas/tables to operational zones and existing reservation/occupancy projections.

## 6. Restaurant-specific ownership matrix

| Capability | Canonical owner | Reuse/integration |
|---|---|---|
| Geometry primitives and legacy document compatibility | alhambra_layout_core | Extend shared core only for domain-neutral primitives |
| Canvas/editor interaction UI | Future shared editor package | Restaurant contributes definitions/renderers; does not fork canvas |
| POS component catalog and data binding | Commerce/POS | Never import into Restaurant spatial domain |
| Dashboard widget composition and metrics | Dashboard | Not interchangeable with freeform physical geometry |
| Venue/floor/area hierarchy | Restaurant | New Restaurant-owned domain contracts |
| Table/seat physical identity and capacity | Restaurant | Stable IDs independent of editor-node IDs |
| Reservations and allocation/holds | Existing reservation owner/host | Layout supplies selectable candidates; host remains allocation authority |
| Orders, kitchen and payment status | Commerce/Order/Kitchen/Payment owners | Read-only operational overlays through host ports |
| Persistence, authorization and tenant scope | Host/domain adapters | Injected; not owned by editor |
| Camera ingestion and AI observations | Optional future vision capability | Non-authoritative observations only |
| 3D rendering | Optional future spatial renderer | Reuses Restaurant IDs and canonical coordinates |

## 7. Recommended integration shape

    Restaurant host
      Restaurant spatial domain
        Venue / Floor / Area
        Table / Seat / Facility / SpatialAssetRef
        Layout draft / Published revision
        Physical-layout validation
      Restaurant extension contribution
        Component definitions / property schemas
        2D renderers / inspectors / placement tools
      Shared layout editor (when supported)
        Viewport / selection / transforms / layers
      alhambra_layout_core
        Geometry / document compatibility primitives

    Host adapters:
      Reservation allocation | POS/Order/Kitchen projections
      Persistence | Tenant scope | Authorization | Realtime transport

The visual node ID is not the restaurant table ID. A visual node may move or resize while physical table identity remains stable. Copying a furniture asset creates a new placed instance; it must not duplicate an operational table identity.

## 8. Risks and safeguards

1. Do not create a third editor. Restaurant consumes the shared editor contract once available.
2. Do not assume ky_layout_builder is a working Dashboard package.
3. Do not use POS ComponentType as a universal enum. Restaurant kinds need their own namespace and schema.
4. Do not convert aggregated zone counts into fabricated table records. Demo data is not a physical floor plan.
5. Do not couple customer availability to canvas state. Allocation and holds must be host-authoritative and concurrency-safe.
6. Do not let layout edits rewrite reservations. Published revisions and stable IDs require explicit reconciliation.
7. Do not treat AI observations as operational truth. They are confidence-bearing, expiring observations requiring review.
8. Do not claim package readiness or test success. This was a remote targeted source/document audit; no local checkout or Dart/Flutter command was run.

## 9. Next implementation milestone

Proceed with Restaurant Spatial Domain M0 / contract-only spike, not a full editor implementation:

1. Define immutable Restaurant-owned IDs and models for Venue, Floor, Area, SpatialObject, Table and optional Seat.
2. Define a layout revision reference and stable mapping between spatial objects and operational entities.
3. Define a minimal geometry adapter over alhambra_layout_core primitives without Flutter dependencies in the domain.
4. Define a read-only mapping from existing RestaurantServiceZone summaries to spatial area summaries; do not infer table positions or seat IDs.
5. Add serialization/golden tests for new Restaurant spatial records.
6. Add a package dependency only after workspace package resolution and dependency direction are verified.
7. Keep rendering, asset authoring, customer selection and live monitoring out of this contract-only milestone.

**Exit gate:** domain contracts and fixtures are reviewed; no current Restaurant behavior changes; no editor source is moved; no POS/Dashboard consumer is broken.


## 10. Restaurant Spatial Domain M0 implementation snapshot

The contract-only spike adds the first additive spatial document boundary in
`modules/fnb/ky_restaurant/lib/src/spatial/`:

- `RestaurantSpatialDocument` with a schema version and immutable collection
  snapshots.
- Venue, floor and area records; floors are venue-scoped and areas are
  floor-scoped.
- Restaurant table and optional seat identities, separate from visual node IDs.
- Typed spatial-object kinds and placed bounds; table placements must reference
  a Restaurant table identity.
- Immutable layout revision metadata, including UTC creation time and optional
  predecessor revision.
- A strict JSON codec and validation for duplicate IDs, missing references,
  non-positive physical dimensions, invalid geometry and unsupported schema
  versions.

The package now depends on the existing pure-Dart `alhambra_layout_core`
geometry package. Restaurant interprets its spatial document coordinates as
millimetres; the editor adapter must convert canvas/screen pixels at the
boundary. No Flutter geometry or editor session state is persisted.

Existing `RestaurantServiceZone` records are not changed. An area may carry an
explicit `serviceZoneId`; the contract does not synthesize table locations,
seat identities or availability from zone aggregates.

This is a first contract slice, not a complete floor-plan domain. In
particular, floor-bound containment, collision rules, polygonal walls, asset
catalogues, import-package security, persistence, publishing workflows,
reservation holds and operational overlays remain later milestones. CI and
local package validation must pass before the contracts are treated as stable.


## 11. Shared editor document adapter M1

The follow-on integration slice adds
`RestaurantLayoutDocumentAdapter` in
`ky_restaurant/lib/src/spatial/`. It projects one Restaurant area into the
existing `LayoutDocument` / `LayoutNode` in-memory contracts:

- Each editor document is scoped to one area; its ID is the area ID.
- Editor node IDs use the spatial placement ID. A table's canonical Restaurant
  table ID remains the separate `domainEntityId`.
- Component kinds use the open namespace `restaurant.<kind>`; the adapter
  rejects unknown kinds and unsupported component versions rather than
  coercing them to a POS component.
- Geometry remains millimetres. Area bounds are floor-local; placed object
  bounds are area-local. Canvas/screen transforms belong to the editor UI.
- Rotation and optional asset references are extension properties, not
  generic-core fields.
- The reverse adapter returns only the selected area's placements. The host
  merges them into a draft and assigns a durable Restaurant revision on save;
  the shared editor's local revision counter is not a server revision.

The adapter deliberately does not import the legacy POS renderer, Riverpod
providers, or the unverified `ky_layout_builder` public package scaffold.
Unknown component payloads are not silently discarded: unsupported kinds or
properties fail conversion and leave the source Restaurant document untouched.

Tests cover area scoping, projection/round-trip, table-vs-node identity,
unknown kinds, wrong-area documents and missing table bindings.

## 12. Validation note from the M0 merge

The M0 PR was merged, but its Package Architecture Guardrails workflow failed
at the repository-wide package inventory step. The log reports existing
undeclared imports and relative imports escaping package `lib/` across
multiple packages (including older `ky_restaurant/lib/restaurant/` sources).
This is not a passing validation signal for M0. The adapter PR must be checked
against the current workflow and the package-specific Flutter analyze/test
commands in a full checkout before merge.
