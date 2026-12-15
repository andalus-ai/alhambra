# Alhambra Layout Editor

Optional Flutter presentation package for the shared layout document and framework-neutral interaction contracts.

## Current canvas

- Renders generic layout-node rectangles and their namespaced kind labels.
- Supports tap selection and Shift+tap multi-selection; Shift+tap on a selected node removes it from the selection.
- Supports dragging one or many selected nodes as one gesture and one history commit, plus empty-space pan and two-pointer pinch zoom.
- Supports optional grid display, grid-snapped movement and four-corner single-node resizing with a fixed opposite anchor and minimum dimensions.
- Emits one immutable document update after a completed move or resize.
- Exposes a canvas-level semantic description for assistive technology.
- Accepts host-provided initial scale, minimum scale and translation for physical coordinate systems such as Restaurant millimetres.

## Multi-selection behavior

Selection is editor-session state, not persisted domain state. Shift+tap toggles a node into or out of the current selection. Dragging any selected node moves the entire selected set by the same world-space delta. The interaction core recomputes each frame from the original document snapshot and commits the completed group move as one document revision/history entry. Selection bounds are available from EditorSelection.boundsIn for later group handles and alignment tools; group resize and alignment guides are not part of this release.

## Extension boundary

This is a generic fallback renderer, not a universal component renderer. POS, Dashboard and Restaurant extensions can register their own visual renderers through an immutable, editor-instance-scoped LayoutComponentRegistry. Inspectors, palettes, tools and domain validation remain extension/host responsibilities. The host owns persistence, IDs, authorization, tenant scope and server concurrency.

The canvas does not own vertical domain validation, physical clearance, collaboration, realtime operational state, image/asset management, import/export UI or 3D rendering.
