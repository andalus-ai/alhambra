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

## Boundaries

This is an interactive-editor renderer adapter, not a storage resolver, asset
browser, import pipeline or physical-layout validator. It does not add a
second gesture engine, node geometry model or shape codec. The host should
rebuild the authorized catalog and editor registry when asset availability
changes. Restaurant owns physical clearance, capacity and table/seat semantics.
