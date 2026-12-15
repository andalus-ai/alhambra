# Alhambra Layout Editor

Optional Flutter presentation package for the shared layout document and
framework-neutral interaction contracts.

## Current canvas

- Renders generic layout-node rectangles and their namespaced kind labels.
- Supports tap selection, single-pointer drag to move selected nodes, drag on
  empty space to pan, and two-pointer pinch zoom.
- Supports optional grid display and grid-snapped movement.
- Commits a completed move as one history entry and emits the committed
  immutable document to the host.
- Exposes a canvas-level semantic description for assistive technology.

## Extension boundary

This is a generic fallback renderer, not a universal component renderer.
POS, Dashboard and Restaurant extensions should contribute their own visual
renderers, inspectors, tools and domain validation through a future scoped
registration API. The host owns persistence, IDs, authorization, tenant scope
and server concurrency.

The first canvas does not yet include resize handles, multi-select gestures,
alignment guides, keyboard editing, per-node accessibility actions, layers,
image/asset management, export/import UI or 3D. These are later milestones.
