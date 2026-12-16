# Alhambra Layout Asset Shape

Optional pure-Dart custom shape asset package. It reuses
`LayoutShapeDefinition`, `LayoutCompositeShapeDefinition` and normalized
path commands from `alhambra_layout_core`; it does not create a parallel
geometry model.

## Included capabilities

- Versioned JSON codec: `alhambra.layout.shape` schema v1.
- Strict validation of normalized path commands and composite placements.
- Immutable catalog snapshots with exact version-pinned references.
- Composite dependency validation, missing-reference detection, cycle
  detection and bounded dependency depth.
- M24 processing adapter that validates and canonicalizes a shape definition
  into an immutable custom-shape rendition.

## Boundaries

This package validates and normalizes shape data; it does not render Flutter
Paths, raster previews, edit shapes or persist catalog records. Hosts own
authorized source reads, tenant-scoped catalog storage, rendition publication,
hashing, search and audit. Preview rendering is a separate optional adapter.
