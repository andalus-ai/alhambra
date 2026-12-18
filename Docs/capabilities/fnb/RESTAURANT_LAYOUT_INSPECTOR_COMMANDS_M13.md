# Restaurant layout inspector and command contract (M13)

**Status:** contract and implementation boundary. This document does not claim a completed inspector UI or persisted command service.

## Goal

Make the existing Restaurant 2D editor practical to author while retaining one shared editor engine. Restaurant owns typed spatial properties and physical validation; `alhambra_layout_editor` owns generic selection, viewport, manipulation and local document history; the host owns trusted scope, persistence, durable IDs, authorization, revisions and publication.

## Verified foundation reused

- `RestaurantSpatialDocument` owns venue/floor/area/table/seat and spatial-object identities. Spatial coordinates are millimetres.
- `RestaurantLayoutDocumentAdapter` projects one area into shared `LayoutDocument` nodes and maps edited nodes back to area-scoped placements.
- `RestaurantLayoutComponentCatalog` defines the seven schema-v1 kinds and their initial dimensions.
- `RestaurantLayoutComponentRegistry` paints Restaurant kinds on the shared canvas.
- `LayoutEditorCanvas` already supports selection, multi-selection, move, pan/zoom and constrained corner resize; the shared editor owns local history for completed gestures.

Do not reimplement any of these mechanics in Restaurant.

## Ownership split

| Concern | Owner |
| --- | --- |
| Field definitions, labels, units, allowed values and domain validation | Restaurant extension |
| Inspector presentation and field widgets | Restaurant extension / host composition |
| Selection, viewport, generic move/resize and editor-local undo/redo | Shared layout editor |
| Restaurant table/seat identity and semantic edits | Restaurant domain command layer |
| Authentication, authorization, tenant/workspace scope, durable ID allocation | Host |
| Persistence, optimistic concurrency, durable revision and publish | Host |
| Audit trail and reservation-safe reconciliation | Host/domain application service |

## Inspector field contract

Inspector fields must be typed descriptors, not a collection of ad-hoc text fields or direct writes into `LayoutNode.properties`.

Every descriptor has:
- stable field key and localized label key;
- value type and optional unit (`mm`, `deg`, count or plain text);
- current value and typed constraints;
- editability/read-only reason;
- validation message keys and severity;
- a patch target identifying geometry, Restaurant spatial object, table, seat or extension metadata.

Initial field groups:

### All placed objects
- X and Y (area-local millimetres)
- Width and height (millimetres; strictly positive)
- Rotation (degrees; finite and normalized for display)
- Lock/visibility only when those states are explicitly supported by the persisted editor document; do not invent persistence fields.

### Tables
- Table code (unique within the host-defined business scope)
- Capacity (positive integer)
- Seat count and seat labels (must remain consistent with canonical seat IDs)
- Shape/dimensions and rotation
- Optional service-zone link only if a valid Restaurant service zone is supplied by the host

Table code, capacity and seats are semantic table data. They must not be persisted as arbitrary renderer-only node properties.

### Walls, doors and windows
- Geometry and rotation
- Opening/segment dimensions where represented by the current kind
- Future access/clearance attributes only after their domain semantics and schema migration are defined

### Furniture and obstacles
- Geometry and rotation
- Optional asset reference; unresolved asset references must be visible and block publish when required

### Labels
- Text is a bounded string property, with explicit schema support before round-trip editing is enabled.
- Until the adapter/codec accepts the text extension, render labels read-only; do not silently drop text on save.

## Patch and command semantics

Use explicit typed intents. The inspector emits a proposed patch; it does not mutate a canonical document or call persistence directly.

Recommended command families:
- `UpdateObjectGeometry(objectId, expectedDraftRevision, bounds, rotation)`
- `UpdateTableDetails(tableId, expectedDraftRevision, code, capacity)`
- `ReconcileTableSeats(tableId, expectedDraftRevision, seatChanges)`
- `UpdateObjectAsset(objectId, expectedDraftRevision, assetId)`
- `DeleteSpatialObject(objectId, expectedDraftRevision)`
- `DuplicateVisualObject(objectId, newObjectId)`
- `DuplicateTable(tableId, newObjectId, newTableId, newSeatIds, newTableCode)`

The host/domain application service must validate scope and permissions, check the expected revision, allocate/verify durable IDs, apply the complete semantic mutation atomically and return the authoritative updated draft/revision.

### Identity invariants

- Duplicating a visual table node must not create a second operational table. Default duplicate behavior clears `domainEntityId` and must reject table kinds until the user chooses an explicit semantic duplicate flow or converts the copy to a non-table placeholder.
- Duplicating a table is a domain operation that creates a new table ID, table code and seat IDs, and links a new placement to that new table.
- Deleting a table placement is not automatically permission to delete its table/seat records. The host must choose an explicit detach, archive or delete policy and protect active reservation references.
- Non-table objects must never carry a table ID.
- Unknown component kinds and unknown extension fields must be preserved or rejected explicitly; never coerce them to another kind.

## Validation policy

Validation is layered:

1. **Editor geometry:** finite coordinates, positive dimensions, configured min/max sizes, safe rotation and grid snapping.
2. **Restaurant domain:** object-kind rules, table capacity/seat consistency, unique table codes, known area/table/asset references and floor/area containment.
3. **Physical policy:** overlap, wall/door clearance, accessible routes, service access and minimum aisle widths. These are configurable policy checks, not universal hard-coded assumptions.
4. **Host/publish:** authorization, tenant scope, optimistic concurrency, active reservation impact, durable revision and audit.

Findings should include stable code, severity, affected object IDs, concise explanation and optional remediation. A warning may be allowed for draft editing; publish-blocking errors must be explicit. Do not treat a geometric overlap as universally invalid: tables may intentionally overlap decorative/background layers, while door swing and access-route conflicts need specialized checks.

## Undo/redo boundaries

- Local move/resize and other purely visual operations may use shared editor snapshot history.
- Semantic table edits (capacity, seat identity, table code, delete/reconcile) must be one atomic Restaurant draft command and produce a corresponding editor projection update.
- Local undo is not a durable audit reversal. Once a host command is persisted, reversal is a new authorized command with a new revision and audit record.
- Do not present editor-local undo as undoing a server-published revision.

## Accessibility and responsive behavior

- Inspector is a bottom sheet or side panel depending on available width; preserve canvas access on mobile.
- Numeric fields support direct entry and step controls, with visible unit labels and validation.
- Every canvas action has an accessible command alternative; drag/resize is never the only way to position or size an object.
- Keyboard shortcuts are additive desktop affordances, not required for touch workflows.
- Selection and inspector focus must remain stable while the viewport resizes.

## Acceptance tests for the implementation slice

- Geometry edits round-trip through the adapter without pixel/mm conversion.
- Invalid, non-finite and non-positive dimensions are rejected before host persistence.
- Table capacity and seat IDs remain consistent through edits.
- Visual duplicate cannot inherit a canonical table ID.
- Semantic table duplication allocates distinct table and seat IDs and a unique code.
- Stale draft revision is rejected without partial mutation.
- Unknown kinds/properties are not silently rewritten or discarded.
- Local visual undo/redo does not claim to reverse persisted host commands.
- Mobile inspector remains usable with the canvas visible and supports accessible non-drag edits.

## Delivery sequence

1. **M13a (this document):** agree ownership, field/patch/command contracts and identity invariants.
2. **M13b:** implement typed Restaurant inspector descriptors and responsive inspector UI; initially enable only fields supported by lossless adapter round-trips.
3. **M13c:** implement explicit Restaurant command handlers for semantic table/seat edits and host revision checks.
4. **M13d:** add Restaurant validation findings and configurable physical-policy checks.
5. **M13e:** expose safe alignment/distribution and keyboard/accessibility commands through shared editor APIs; avoid a Restaurant-local history implementation.

M13a is complete as a design/contract milestone. **M13b UI implementation is now present**: `RestaurantLayoutInspector` edits losslessly supported geometry (X/Y/width/height in millimetres and rotation in degrees), validates input, and emits a typed patch; table semantic details remain read-only. Focused widget tests are authored but have not yet been executed. M13c-M13e remain planned.
