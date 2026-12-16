# Alhambra Layout Asset Shape Editor

Optional Flutter integration between the reusable vector shape catalog and the
shared LayoutEditorCanvas.

## Usage

Construct this extension from a tenant/document-authorized
LayoutShapeCatalogSnapshot, add its renderer to the editor registry, and use
paletteItems to populate the host's shape palette. A palette item creates a
canonical LayoutNode with kind alhambra.shape.asset and properties
shapeAssetId plus shapeVersion.

The node references an exact immutable asset version. It does not copy path
commands into the layout document, and it does not create a Restaurant table,
seat or other domain entity. Hosts remain responsible for persistence,
authorization, asset lifecycle and migration behavior.

## Rendering

- Paints normalized path commands directly through Flutter Path/Canvas.
- Supports move, line, quadratic, cubic and close operations.
- Resolves composite parts by exact asset ID/version and applies normalized
  placement and rotation.
- Uses the shared LayoutComponentRegistry; no global renderer registration.
- Shows a visible placeholder when a referenced exact version is not present
  in the supplied catalog.

## Editing

- `LayoutShapePathEditing` creates validated immutable path-definition drafts by moving anchors/control points or replacing a command. Coordinates remain normalized to 0..1.
- `LayoutShapeInspector` exposes per-placement fill, stroke, stroke width and rotation through callback-driven node updates.
- Inspector presentation properties belong to the placement node. They do not mutate shared source assets.
- Publishing changed path geometry must create a new immutable asset version; never overwrite a version referenced by existing layouts.

The host commits inspector callbacks through its document/history boundary and owns durable persistence, authorization, asset versioning, audit and conflict handling. Restaurant retains physical layout validation and domain semantics.

## Pointer-driven path editing

Embed `LayoutShapePathEditor` for anchor and curve control-point manipulation.
It renders visible handles and control guides, supports optional normalized
grid snapping, and emits transient drafts during drag plus one completion
callback. The host should commit only the completed definition as one undo
step and publish it as a new immutable asset version.

## Boundaries

This is an interactive-editor renderer adapter, not a storage resolver, asset
browser, import pipeline or physical-layout validator. It does not add a
second gesture engine, node geometry model or shape codec. The host should
rebuild the authorized catalog and editor registry when asset availability
changes. Restaurant owns physical clearance, capacity and table/seat semantics.


## Composite shape editing (M32)

Use `LayoutCompositeShapeEditing` for immutable part-level transforms,
add/remove/duplicate/reorder, edge alignment and equal-gap distribution.
Every edit preserves the child part's exact asset ID and version. Operations
validate normalized bounds and reject invalid edits rather than silently
clamping or changing the referenced asset.

Embed `LayoutCompositeShapeInspector` for part selection and transform
controls. It resolves labels only from the supplied catalog snapshot and
shows a missing-version state when an exact child reference is unavailable.
Slider movement emits transient candidates; the completion callback is the
host's history-commit boundary. Toolbar operations emit one candidate and one
completion callback.

The host owns composite asset version allocation, persistence, authorization,
undo/redo, audit and conflict handling. Publishing a changed composite must
create a new immutable version. Existing published layouts and composites
continue to resolve their exact pinned child versions.
