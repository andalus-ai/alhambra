# Alhambra Layout Editor

Optional Flutter presentation package for the shared layout document and framework-neutral interaction contracts.

## Current canvas

- Renders generic layout-node rectangles and their namespaced kind labels.
- Supports tap selection and Shift+tap multi-selection; Shift+tap on a selected node removes it from the selection.
- Supports dragging one or many selected nodes as one gesture and one history commit, plus empty-space pan and two-pointer pinch zoom.
- Supports optional grid display, grid-snapped movement, smart alignment snapping and four-corner single-node resizing.
- Smart snapping aligns selected bounds' left/center/right and top/center/bottom features with unselected node features within a configurable world-unit threshold.
- Displays transient vertical/horizontal alignment guides while a drag is active; guides are never serialized.
- Emits one immutable document update after a completed move or resize.
- Exposes a canvas-level semantic description for assistive technology.
- Accepts host-provided initial scale, minimum scale and translation for physical coordinate systems such as Restaurant millimetres.

## Multi-selection and snapping

Selection is editor-session state, not persisted domain state. Shift+tap toggles a node into or out of the current selection. Dragging any selected node moves the entire selected set by the same world-space delta.

The editor applies grid snapping first, then alignment snapping to the translated selection bounds. Alignment candidates exclude selected nodes and use a world-space threshold (alignmentSnapThreshold, default 8). The nearest eligible candidate is selected independently per axis. The visual guides show the matched alignment and disappear when the gesture ends. Hosts can disable alignment snapping or configure the threshold for their coordinate system.

## Extension boundary

This is a generic fallback renderer, not a universal component renderer. POS, Dashboard and Restaurant extensions can register their own visual renderers through an immutable, editor-instance-scoped LayoutComponentRegistry. Inspectors, palettes, tools and domain validation remain extension/host responsibilities. The host owns persistence, IDs, authorization, tenant scope and server concurrency.

Smart alignment is visual/editor geometry only. It does not enforce Restaurant clearance, circulation widths, accessibility routes, walls, doors or table capacity; those remain Restaurant spatial-domain validations. The canvas does not own collaboration, realtime operational state, image/asset management, import/export UI or 3D rendering.
