# Restaurant spatial layout builder architecture

**Status:** proposed architecture baseline. This document records intended
boundaries and design constraints; it does not claim that the described
capabilities are implemented or that existing layout-builder code has been
fully audited.

## 1. Purpose

Provide a reusable, mobile-first 2D spatial editor and restaurant floor-plan
runtime. Restaurant operators can model a venue with multiple floors and areas,
place and customize tables/seats/furniture, publish a versioned layout, and
let customers or staff interact with the same stable spatial identities.

The first delivery is **2D**. Import/export and a reusable asset system are
part of the 2D foundation. 3D rendering and camera/AI intelligence are later,
optional extensions that must not block or complicate the first 2D release.

## 2. Existing-code consolidation is the first gate

Alhambra has multiple layout-related concepts. Agents must locate and inspect
the actual current paths before proposing code movement:

- `layout_builder`: reported as the existing POS catalog/layout editor.
- `ky_layout_builder`: reported as the dashboard layout editor.
- `ky_restaurant`: restaurant operations and floor-related presentation.
- Any other layout, canvas, diagram, seating, floor-plan or spatial packages
  discovered by repository-wide search.

The reported path `modules/tools/layout_builder` was not verified at the time
this baseline was written. Do not assume that path exists or create a
replacement package based on the name alone.

Produce a source/consumer reuse matrix covering package manifests, public
exports, editor state, geometry, canvas/rendering, selection, transforms,
layers, history, serialization, assets, import/export, routes, providers,
generated files, persisted formats and tests.

### Consolidation decision

Aim for **one reusable editor foundation with domain-specific contributions**,
not one universal domain model and not three copied editors.

| Concern | Shared editor foundation | Domain-owned contribution |
|---|---|---|
| Canvas/viewport, zoom/pan, coordinate transforms | Yes | Domain-specific defaults |
| Geometry, hit testing, selection, transforms | Yes | Semantic constraints |
| Layers, grouping, snapping, undo/redo | Yes | Domain policies and commands |
| Asset registry and document serialization | Extension contracts | Domain asset definitions/codecs |
| POS catalog arrangement | Reuse foundation where compatible | POS/catalog semantics and renderer |
| Dashboard composition | Reuse compatible primitives selectively | Widget grid, responsive breakpoints and dashboard persistence |
| Restaurant floor plan | Reuse spatial editing primitives | Venue/floor/area/table/seat semantics |

Do not force dashboard grid constraints into free-form spatial geometry.
Do not make POS catalog cards behave like physical furniture. A shared engine
must support separate document schemas, component catalogs, validators,
property editors and renderers.

No code may be moved, deleted, renamed or have its public API changed until
consumers and persisted-format compatibility have been traced. Prefer additive
adapters and forwarding exports during migration.

## 3. Target architecture and ownership

### 3.1 Reusable layout/editor foundation

Own only domain-neutral editing primitives:

- Document/session lifecycle and schema-versioned document envelope.
- 2D viewport, world/canvas/screen coordinate transforms and camera state.
- Geometry primitives, hit testing, selection, snapping and manipulation.
- Layers, grouping, ordering, alignment, distribution and constraints.
- Undo/redo command history and optional collaboration seams.
- Asset references, metadata, loading and caching contracts.
- Import/export extension points and renderer/property-editor registries.

It must not own restaurant reservations, seating allocation, POS catalog
business rules, dashboard widget semantics, camera surveillance or AI policy.

### 3.2 Restaurant spatial domain

Restaurant owns the meaning and lifecycle of:

- Venue, floor, area/zone and connections between areas.
- Table, seat, booth, bar position, service station and facility references.
- Stable IDs, capacity, accessibility attributes and operational policies.
- Draft/published layout revisions and compatibility with reservations.
- Mapping between visual components and operational table/seat identities.

An asset definition (for example, a 120 cm round table) is a reusable visual
template. A placed table is a venue-owned instance with a stable identity.
A seat is separately addressable only when the business workflow requires
individual seat selection or allocation.

### 3.3 Runtime and integrations

The restaurant host/application composes reservation, Commerce/POS, order,
kitchen, workforce and realtime services through explicit host-owned ports.
The layout editor is not the authority for reservations, orders, payments,
occupancy or authorization.

A future spatial digital twin is a read model that combines authoritative
operational events and optional observations. It must not become a second
write-side owner for those domains.

### 3.4 Optional extensions

- `ky_restaurant`: restaurant spatial semantics and workflows.
- Optional future `ky_restaurant_3d`: 3D renderer and 3D asset adapters.
- Optional future `ky_restaurant_vision`: camera ingestion, AI observations
  and spatial intelligence.

Names are proposals, not a mandate to create packages now. Split only when
independent adoption, dependencies, ownership or release lifecycle justify it.

## 4. Spatial document and geometry model

Use a canonical real-world unit (recommend millimetres or metres, selected
once and documented). Keep world coordinates independent of zoom, device
pixels and screen density.

Minimum geometry vocabulary:

- Point/vector, size, axis-aligned and rotated rectangle.
- Circle/ellipse, polygon, polyline, line/wall and arc.
- Text and image bounds.
- Groups and reusable component instances.

Minimum editing operations:

- Move, rotate, resize, mirror, duplicate and delete.
- Group/ungroup, lock/hide, z-order and layer assignment.
- Grid and guide snapping, alignment and distribution.
- Multi-select, keyboard shortcuts where supported, touch gestures and
  deterministic undo/redo.

Define transform direction and origin conventions explicitly. Avoid mixing
logical pixels, physical pixels and real-world measurements in persisted
geometry. Use spatial indexing or equivalent acceleration for large plans;
virtualize rendering and hit testing outside the viewport.

## 5. Asset and customization system

### Asset categories

1. **Primitive shapes:** rectangle, rounded rectangle, circle, ellipse,
   polygon, line, arc and custom path.
2. **Restaurant furniture:** table variants, chairs, stools, booths, sofas,
   counters and communal seating.
3. **Architectural elements:** walls, partitions, doors, windows, stairs,
   elevators and openings.
4. **Facilities:** restrooms, service stations, host stand, kitchen pass,
   pickup counter and accessibility facilities.
5. **Decorative objects:** plants, lamps, dividers and signage.
6. **Images and textures:** uploaded reference images, logos, floor textures,
   materials and background imagery.
7. **Composite assets:** reusable groups such as a booth plus table and seats.

### Asset definition contract

Each asset definition should carry a stable ID, name, category, asset type,
schema/version, thumbnail, source/provenance, license/usage terms, default
dimensions, supported variants, editable properties and tags. Asset files and
document instances must be referenced, not duplicated inline without limits.

Support system-provided, workspace/team and user-created libraries with
explicit visibility and ownership. Custom asset authoring should eventually
allow drawing primitives, importing supported vectors/images, grouping
existing objects, defining editable properties and saving a reusable template.

### Backgrounds and reference plans

Support solid colors, gradients, patterns, textures, uploaded images and
imported floor-plan references. Provide opacity, scale, crop, rotation,
position, lock and visibility controls. Allow calibration against a known
real-world measurement so the reference image can be aligned to the world
coordinate system.

A background/reference image is not automatically a validated architectural
plan and must not silently define dimensions or seating capacity.

## 6. Import, export and document portability

Prioritize formats by implementation value:

| Format | Initial policy |
|---|---|
| Native versioned JSON document | Required |
| Packaged ZIP project with manifest and assets | Required |
| SVG | Import/export where safe and supported |
| PNG/WebP | Raster export and image asset import |
| JPEG | Image asset import/reference |
| PDF | Optional reference import and print/export; define rasterization behavior |
| DXF | Later, after geometry mapping and compatibility tests |
| GLB/ glTF, OBJ | Future 3D asset exchange, not a 2D release dependency |

A proposed native archive may contain:

```text
project.alhambra.zip
  manifest.json
  project.json
  venue/
    venue.json
    floors/
    areas/
  assets/
    shapes/
    furniture/
    images/
    textures/
    backgrounds/
  previews/
  metadata/
    licenses.json
    provenance.json
```

The manifest must declare schema version, application/exporter version,
document identity, asset inventory and checksums where practical. Import must
validate schema, references, dimensions, file types and size limits; reject
path traversal, unsafe SVG/script content and unsupported embedded payloads.
Unknown optional fields should be preserved when feasible. Migrations must be
explicit and tested against golden fixtures.

Exporting a layout must not export reservations, customer personal data,
orders, payment data or raw camera footage by default. Operational snapshots
and layout design files are separate export concerns.

## 7. Venue, floor and area composition

Model the hierarchy as:

```text
Venue
  Floor
    Area / Zone
      Spatial objects
        Table / Seat / Furniture / Facility
```

A floor can contain multiple areas. Areas may represent indoor dining,
terrace, private room, bar, waiting zone or other venue-defined spaces.
Each area may have its own dimensions, background/reference plan, object
collection, capacity policy and access/operating metadata.

Support floor/area duplication from templates, copy/paste between compatible
areas, and controlled reuse of venue templates. Define cross-area connections
such as stairs, elevators and doors without assuming all areas are on one
continuous plane.

## 8. Restaurant semantic catalog and validation

The restaurant contribution supplies typed component definitions and property
editors for tables, seats, booths, bar counters, communal tables, service
stations, doors, windows, walls, stairs, elevators and facilities.

Keep visual shape separate from semantic type. A table may render as a circle,
rectangle, polygon or imported custom shape while retaining table semantics,
capacity and stable ID.

Pre-publication validation should report, not silently repair:

- Duplicate or missing identities and unresolved asset references.
- Objects outside floor/area bounds and unintended overlaps.
- Table/seat capacity inconsistencies.
- Door/access path and configured clearance violations.
- Invalid area membership and inaccessible or disconnected areas where
  relevant policies require connectivity.
- Invalid geometry, dimensions or unsupported asset versions.

Make validation rules configurable by venue policy and jurisdiction; do not
hard-code one universal accessibility or building-code interpretation.

## 9. Revisions and publishing

Separate editable drafts from published revisions. A published revision is
immutable and identified by a stable revision ID. Reservations and active
service sessions must retain a reference to the relevant stable table/seat
identity and, where required, layout revision.

Layout edits must not silently delete, reassign or repurpose identities that
are referenced by active/future reservations. Provide explicit reconciliation
plans for moving, merging, splitting, disabling or replacing tables/seats.
Require operator confirmation for ambiguous mappings and preserve audit history.

## 10. Customer selection and operational runtime

Customer-facing selection may support whole-table selection, individual-seat
selection, adjacent seats, compatible combined tables and area preferences.
The UI should filter by date/time, party size, accessibility and service
availability, and show only options the host has authorized for the booking
flow.

A visual availability indicator is a projection, not the source of truth.
Use a server/host-authoritative, atomic allocation or expiring hold mechanism
with idempotent confirmation and expiry/release behavior. Handle concurrent
customers selecting the same capacity safely.

Keep reservation, seating/occupancy, order preparation, payment and cleaning
as separate lifecycles. Build a derived floor view from their correlated
events; do not collapse them into one overloaded table-status enum.

Staff views may overlay reservation, occupied/available, order, kitchen,
cleaning, waitlist and service attention information. Stale, delayed and
unknown data must be visibly distinguishable from confirmed state.

## 11. Realtime and digital twin

Realtime transport is host-selected. The restaurant module consumes typed,
tenant-scoped snapshots/events through ports and handles reconnect, duplicate,
out-of-order and stale updates. Define event identity, sequence/revision,
occurred-at/received-at timestamps and replay/resynchronization semantics.

A digital twin is a projection of:
- Published spatial layout and stable object identities.
- Authoritative reservation, order, POS and staff/workflow events.
- Optional, explicitly untrusted spatial observations.

AI observations must never directly mutate authoritative reservation,
payment, order or inventory state.

## 12. Future webcam and AI intelligence

This is explicitly out of initial 2D scope. Design extension seams without
shipping camera ingestion or inference as a dependency of the editor.

Potential use cases include approximate table occupancy, queue length,
congestion/heat maps, service-activity hints and discrepancies between
observed activity and POS/reservation events. Initial scope should avoid
face recognition, biometric identification, emotion inference and persistent
person tracking.

Future camera model/configuration may include camera ID, venue/floor/area,
position, orientation, field of view, calibration, source type, health,
inference configuration and retention policy. Support for USB, mobile, IP,
RTSP, ONVIF or NVR sources must be evaluated per platform and host adapter;
do not promise universal support.

Conceptual pipeline:

```text
Camera source
  -> host/edge ingestion
  -> inference
  -> camera-to-world coordinate mapping
  -> spatial object association
  -> expiring SpatialObservation
  -> digital-twin projection and operator review
```

Observations should include source, observed time, spatial position/region,
associated object when confident, confidence, expiry and model/config version.
Use edge inference where practical to reduce latency, bandwidth and exposure.
Raw footage should not be retained by default.

Privacy and safety gates include applicable Indonesian and other deployment
jurisdiction requirements, clear notices and lawful basis, purpose limitation,
strict access controls, encryption, audit, configurable retention/deletion,
manual review of low-confidence observations and a disable switch. Do not
treat an AI estimate as proof of an individual's identity or conduct.

## 13. Future 3D

3D is a renderer and asset extension over the same spatial identities and
venue semantics, not a second restaurant domain. Keep 2D as the authoritative
editing surface initially.

Future mapping includes 2D x/y plus elevation/z, object height/depth,
wall extrusion, material/texture, lighting, camera/view configuration and
optional GLB/glTF assets. Potential experiences include generated 3D previews
from 2D plans, walkthroughs, perspective/orthographic views and live
operational overlays.

Select a Flutter-compatible rendering approach only after a focused
technical spike covering mobile performance, web/desktop support, asset
loading, accessibility, memory and licensing. Do not force the Tenun chart
stack into spatial rendering.

## 14. Cross-platform and quality requirements

- Mobile-first authoring with touch-friendly handles, gestures and panels.
- Tablet-optimized staff operation and floor monitoring.
- Desktop/web precision editing with keyboard and pointer support.
- Responsive UI must not change canonical geometry or document semantics.
- Offline draft editing may be supported, but publish and reservation
  allocation remain host-authoritative.
- Tenant/workspace isolation, host authorization and audit are mandatory.
- Localized labels belong to the owning module's localization catalogs.
- Add geometry/property-based tests, serialization golden tests, import
  security tests, interaction tests, renderer goldens and host integration
  tests.
- Profile large plans; define measurable object-count, frame-time and memory
  targets before optimization claims.

## 15. Architecture acceptance criteria

The architecture is ready to move into implementation only when:

1. Existing editor implementations and their consumers are inventoried.
2. A reuse matrix identifies exactly which engine primitives can be shared.
3. POS, dashboard and restaurant document/domain semantics remain distinct.
4. Ownership, package dependency direction and extension contracts are agreed.
5. Coordinate units/transforms and document versioning are specified.
6. Migration and persisted-data compatibility gates are documented.
7. The first 2D milestone can be delivered without 3D or AI dependencies.


## 10. Shared layout asset metadata

The reusable asset contract belongs in `alhambra_layout_core`, not in
Restaurant or POS/Dashboard vertical packages. It defines a versioned
`LayoutAssetReference` and immutable `LayoutAssetMetadata` with asset kind,
MIME type, declared byte length and SHA-256, optional intrinsic dimensions,
system/workspace/personal owner scope, license, provenance and derived
variants.

Binary data, storage URLs, signed URLs and temporary paths are not embedded in
layout documents. Hosts resolve references through an authorized asset
repository and must independently inspect uploaded bytes, signatures, quotas,
decompression limits and active content. Metadata is not an authorization
credential or a security scan result. Imported ownership fields must never
override trusted host scope.

The Restaurant-specific integration and follow-on gates are recorded in
[RESTAURANT_LAYOUT_ASSET_METADATA_M14A.md](RESTAURANT_LAYOUT_ASSET_METADATA_M14A.md).

## 11. Image/vector ingestion safety and previews

The shared alhambra_layout_core asset policy accepts trusted inspection results
for PNG, JPEG, WebP and sanitized SVG. Enforce configurable file-byte,
raster-dimension, raster-pixel and SVG-byte limits. Never trust a client MIME
declaration or filename as proof of file type.

The host must own signature inspection, bounded decoding, SHA-256 verification,
SVG parsing/sanitization, malware scanning, quotas, authorization and storage.
Reject SVG active content and external references; do not fetch remote resources
during import. Sanitization must use a maintained parser, not regular
expressions.

Generate thumbnails and editor previews as separately hashed immutable asset
variants using bounded rendition specs. Do not embed binary bytes, storage
paths or signed URLs in spatial documents. Image rendering in the shared canvas
remains a separate integration milestone because it needs asynchronous
resolution, caching, loading/error states and platform verification.

## 12. Host-resolved asset preview presentation

The Flutter shared editor exposes a host-injected preview resolver keyed by
immutable asset reference and rendition ID. Asset palette/inspector widgets
show loading, unavailable/error and image states without placing storage or
authorization logic in the editor. Provider-future caching is bounded and
version/rendition keyed; hosts clear or invalidate it when identity, tenant,
workspace or permissions change.

CustomPainter and LayoutNodePainter remain synchronous and side-effect free.
Do not perform network or storage I/O during paint. Canvas image/background
nodes require a later design for pre-resolved image snapshots, cache
invalidation, hit testing, crop/rotation and lifecycle.
