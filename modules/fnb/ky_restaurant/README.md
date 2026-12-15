`ky_restaurant` provides reusable restaurant operations UI for Kaysir-style
apps. It exposes route metadata, typed snapshot models, demo operating data, and
a responsive `RestaurantWorkspaceScreen`.

## Features

- Service pulse view for floor, kitchen, menu, and shift attention.
- Actionable operational briefing recommendations with priority and reason
  signals derived from each live snapshot.
- Compact priority watch strip for fast triage and view switching.
- Operational insight cards with deep links for menu risk, margin, prep speed,
  and kitchen load.
- Workspace command center for active lenses, menu search, refresh state,
  responsive signal chips, per-lens/search clearing, and quick reset.
- Quick view presets for rush watch, floor recovery, menu risk, margin focus,
  and kitchen load lenses.
- Shared panel header and badge primitives for consistent scan-friendly cards.
- Shared empty-state treatment with quick filter recovery actions.
- Menu search field with clearable, filter-aware results.
- Menu sort modes for demand, risk, margin, and prep-time decisions.
- Menu signal, summary, filter, and sort names are compatibility aliases for
  shared `FnbMenuSignal*` core models.
- Shared menu, item, category, availability, and recipe aliases from
  `ky_fnb_core` for menu management workflows.
- Catalog readiness widgets that use shared menu and recipe data to surface
  missing recipe links, allergen paths, availability gaps, and margin context.
- Restaurant catalog entry and summary names are compatibility aliases for the
  shared `FnbMenuCatalogEntry` and `FnbMenuCatalogSummary` core models.
- Floor plan readiness panels with occupancy summary and pressure filters.
- Menu mix panels with availability watch, margin, prep, and restock filters.
- Kitchen flow panels with pressure summary, top-station pressure callout, and
  station filters.
- Shift follow-up task progress with open, attention, and done filters.
- Filterable recent action timeline for task, floor, kitchen, and menu updates.
- Workspace-level panel filter preferences that persist across view changes.
- Workspace-level menu search persistence across restaurant views.
- Serializable workspace preferences controller for host-managed persistence.
- Snapshot freshness indicators for updated, refreshing, and stale data states.
- One-step undo feedback for successful workspace commands.
- Reusable action dispatcher for routing workspace commands outside the screen.
- Shared priority selector for floor, kitchen, menu, and task attention.
- Route definitions that host apps can adapt into their own router/sidebar.

## Usage

```dart
import 'package:ky_restaurant/ky_restaurant.dart';

RestaurantWorkspaceScreen(
  initialView: RestaurantWorkspaceView.floor,
  onViewChanged: (view) => router.go(RestaurantRoutes.pathForView(view)),
);
```

Pass a `RestaurantWorkspacePreferencesController` when a host app wants to keep
the selected view and active lenses alive across route rebuilds:

```dart
final preferences = RestaurantWorkspacePreferencesController(
  initialPreferences: RestaurantWorkspacePreferences.fromJson(savedJson),
);

RestaurantWorkspaceScreen(
  preferencesController: preferences,
  onPreferencesChanged: (next) => saveJson(next.toJson()),
);
```

Use `preferences.preferences.toJson()` and
`RestaurantWorkspacePreferences.fromJson(savedJson)` to bridge into whatever
storage the host app already uses. Restored views are normalized against the
screen's `views` list, so hidden modules do not become active accidentally.

Use a repository when the workspace should load live data:

```dart
RestaurantWorkspaceScreen(
  repository: CallbackRestaurantSnapshotRepository(() {
    return api.fetchRestaurantSnapshot();
  }),
);
```

Host apps can use `restaurantRouteDefinitions` to add menu entries and router
targets without duplicating labels, paths, or descriptions.

Controller actions such as `completeTask`, `updateZoneStatus`,
`updateStationStatus`, and `resolveMenuRisk` update the snapshot and append a
bounded `RestaurantOperationActivity` entry for the visible action timeline.

## Structure

- `lib/src/models`: immutable snapshot and view models.
- `lib/src/data`: demo data for previews and tests.
- `lib/src/widgets`: reusable workspace widgets.
- `legacy`: archived prototypes excluded from analysis.


## Restaurant spatial layout

The restaurant floor-plan/layout-builder direction is documented separately
from general F&B consolidation:

- [Restaurant layout builder architecture](../../../Docs/capabilities/fnb/RESTAURANT_LAYOUT_BUILDER_ARCHITECTURE.md)
- [Restaurant layout builder roadmap M0](../../../Docs/migrations/fnb/RESTAURANT_LAYOUT_BUILDER_ROADMAP_M0.md)

The spatial domain and area adapter are implemented. Restaurant now contributes
its own renderers to the shared `alhambra_layout_editor` canvas through
`RestaurantLayoutComponentRegistry` and `RestaurantLayoutEditorCanvas`. The
wrapper fits millimetre-based area geometry to the available viewport; the
shared editor continues to own gestures, selection and local history. See the
[M11 Restaurant editor extension](../../../Docs/capabilities/fnb/RESTAURANT_LAYOUT_EDITOR_EXTENSION_M11.md).


### Restaurant layout authoring palette

M12 adds an extension-owned component catalog and a touch-friendly
`RestaurantLayoutPalette`. The host supplies the selected area, an
area-local insertion point in millimetres, identity generators and a callback
that merges the resulting placement draft.

A table placement draft contains three linked identity layers: the spatial
placement ID, canonical Restaurant table ID and individual seat IDs. The host
must persist these records together. Non-table placements do not create
business entities. See the
[M12 palette contract](../../../Docs/capabilities/fnb/RESTAURANT_LAYOUT_PALETTE_M12.md).


### Restaurant layout property inspector

M13b adds `RestaurantLayoutInspector` for the selected spatial object. It edits
area-local X/Y, width/height (millimetres) and rotation (degrees), validates
finite values and positive dimensions, and emits a typed
`RestaurantLayoutGeometryPatch`. The host decides how to merge and persist the
patch. For tables, canonical code, capacity and seat count are displayed as
read-only until M13c adds revision-checked semantic commands. The host composes
this inspector beside the canvas on wide screens or in a bottom sheet on narrow
screens; the inspector itself remains presentation-only.


### Restaurant semantic layout commands (M13c)

`RestaurantSpatialCommandService` applies immutable, revision-checked draft commands for table details, seat reconciliation, semantic table duplication, placement detachment and guarded table deletion. It validates each resulting spatial document and supports instance-local idempotent replay.

The service is an in-memory domain application helper, not persistence or authorization. The host must provide trusted scope, durable ID allocation, durable idempotency, atomic optimistic-concurrency persistence, audit and reservation-aware policies. Seat removal and table deletion are blocked unless the injected host policy approves. Detaching a visual placement never deletes its canonical table or seats.

Focused tests are authored but have not been run locally; rely on actual CI results.


### Spatial validation (M13d)

The exported `RestaurantSpatialValidator` produces stable, immutable findings for floor/area containment, object containment and overlap, duplicate table codes, seat-label warnings, table-size policy, configured door approach and pairwise aisle-gap screening. `RestaurantValidationReport.canPublish` is advisory: the host must revalidate the exact revision and enforce authorization and reservation checks when publishing.

Physical standards are host-configured in millimetres; no jurisdictional accessibility standard is assumed. Rotated-object AABB checks and door/aisle checks are screening heuristics, not compliance certification. Focused tests are authored but not yet executed locally.


### Accessible editing and arrangement (M13e)

Restaurant reuses the shared editor's multi-selection, group resize, alignment,
distribution, snapping, keyboard commands and canvas semantic description.
All arrange operations remain in millimetres and update editor placements only;
the host must adapt, validate and persist the resulting Restaurant draft.
The visible labeled toolbar is the primary touch path, while keyboard commands
are additive. Canvas-level semantics are not a claim of complete screen-reader
object navigation. See
[Restaurant accessible editing and arrangement M13e](../../../Docs/capabilities/fnb/RESTAURANT_LAYOUT_ACCESSIBLE_ARRANGEMENT_M13E.md).


### Shared layout asset metadata (M14a)

The reusable, Flutter-independent asset identity and metadata contract lives
in `alhambra_layout_core`. Use `LayoutAssetReference(assetId, version)`
and `LayoutAssetMetadata` rather than introducing a Restaurant-specific
asset record. Metadata includes MIME type, byte length, SHA-256, optional
dimensions, ownership scope, license, provenance and variants. Binary content
and storage URLs are deliberately excluded; the host resolves references
through an authorized asset repository. See
[Restaurant layout asset metadata M14a](../../../Docs/capabilities/fnb/RESTAURANT_LAYOUT_ASSET_METADATA_M14A.md).


### Shape and furniture library (M14b)

The Restaurant package exports `RestaurantFurnitureCatalog`, a reusable
starter catalog of normalized vector shapes and millimetre-sized furniture
presets (chairs, armchairs, sofas, booths, counters, bars, service stations,
storage cabinets, dividers and planters). These are visual templates, not
operational entities. Use the shared `LayoutShapeDefinition` /
`LayoutCompositeShapeDefinition` contracts from `alhambra_layout_core`.
Placement must still go through the Restaurant layout factory and host command
boundary; do not create table/seat identities from furniture presets.

### Layout image and vector assets

The shared layout core now defines safe import-policy inputs for PNG, JPEG,
WebP and sanitized SVG, plus bounded thumbnail/editor-preview rendition
specifications. The host must inspect actual bytes, decode safely, sanitize
SVG, scan, authorize and store assets. These contracts do not yet add image
upload UI or image rendering to the shared canvas. See
[layout image/vector import policy M14c](../../../Docs/capabilities/fnb/RESTAURANT_LAYOUT_IMAGE_VECTOR_IMPORT_M14C.md).
