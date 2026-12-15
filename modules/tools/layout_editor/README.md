# Alhambra Layout Editor

Optional Flutter presentation package for the shared layout document and
framework-neutral interaction contracts.

## Current canvas

- Renders generic layout-node rectangles and their namespaced kind labels.
- Supports tap selection, single-pointer drag to move selected nodes, drag on
  empty space to pan, and two-pointer pinch zoom.
- Supports optional grid display, grid-snapped movement and corner resizing with a fixed opposite anchor.
- Enforces minimum node dimensions during resize and commits a completed resize as one history entry.
- Commits a completed move as one history entry and emits the committed
  immutable document to the host.
- Exposes a canvas-level semantic description for assistive technology.
- Accepts host-provided initial scale, minimum scale and translation so domains
  with physical units (for example Restaurant millimetres) can fit their world
  geometry into the available viewport. Viewport-only resize updates do not
  reset the current document history.

## Extension boundary

This is a generic fallback renderer, not a universal component renderer.
POS, Dashboard and Restaurant extensions can register their own visual
renderers through an immutable, editor-instance-scoped
`LayoutComponentRegistry`. Each renderer receives the original `LayoutNode`,
world-space bounds, selection state and current scale. Duplicate kinds are
rejected deterministically. There is no global mutable registry or universal
component enum. Inspectors, palettes, tools and domain validation remain
extension/host responsibilities. The host owns persistence, IDs, authorization,
tenant scope and server concurrency.

The first canvas does not yet include resize handles, multi-select gestures,
alignment guides, keyboard editing, per-node accessibility actions, layers,
image/asset management, export/import UI or 3D. These are later milestones.
