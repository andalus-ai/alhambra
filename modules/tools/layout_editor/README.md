# Alhambra Layout Editor

Optional Flutter presentation package for the shared layout document and framework-neutral interaction contracts.

## Current canvas

- Renders generic layout-node rectangles and namespaced kind labels through an optional editor-scoped renderer registry.
- Supports tap selection and Shift+tap multi-selection; Shift+tap toggles a node in or out of the selection.
- Supports dragging one or many selected nodes as one gesture and one history commit, plus empty-space pan and two-pointer pinch zoom.
- Supports optional grid display, grid-snapped movement, smart alignment snapping and transient alignment guides.
- Supports four-corner single-node resizing and four-corner multi-selection group resizing. Group resize preserves relative geometry using a common X/Y scale and commits one document revision.
- Shows a selection outline and corner handles for the active selection. Handle hit targets are larger than their visible affordances to support touch input.
- Provides six alignment commands and horizontal/vertical equal-gap distribution in a horizontally scrollable toolbar when multiple nodes are selected.
- Emits one immutable document update after a completed move, resize or arrange command.
- Exposes a canvas-level semantic description for assistive technology.
- Accepts host-provided initial scale, minimum scale and translation for physical coordinate systems such as Restaurant millimetres.

## Arrange commands and keyboard access

The toolbar offers Align left, Center H, Align right, Align top, Center V, Align bottom, Distribute H and Distribute V. Distribution requires at least three selected nodes. Alignment preserves node sizes; distribution preserves sizes and outermost positions while making edge gaps equal.

When the canvas has keyboard focus and at least two nodes are selected, these shortcuts are available:

| Shortcut | Command |
| --- | --- |
| Ctrl/Cmd + Shift + L | Align left |
| Ctrl/Cmd + Shift + C | Center horizontally |
| Ctrl/Cmd + Shift + R | Align right |
| Ctrl/Cmd + Shift + T | Align top |
| Ctrl/Cmd + Shift + M | Center vertically |
| Ctrl/Cmd + Shift + B | Align bottom |
| Ctrl/Cmd + Shift + H | Distribute horizontally |
| Ctrl/Cmd + Shift + V | Distribute vertically |

The visible toolbar remains the primary touch-friendly command surface; shortcuts are an additional path, not a requirement.

## Multi-selection, resize and snapping

Selection is editor-session state, not persisted domain state. Dragging any selected node moves the entire selected set by the same world-space delta. Dragging a group corner scales each selected node's position and dimensions relative to the group's bounding rectangle. The opposite group corner remains fixed; the target bounds are constrained to a positive minimum extent.

The editor applies grid snapping first, then alignment snapping to the translated selection bounds. Alignment candidates exclude selected nodes and use a world-space threshold (alignmentSnapThreshold, default 8). The nearest eligible candidate is selected independently per axis. Guides disappear when the gesture ends.

## Layer panel

The shared editor includes a layer panel listing nodes in draw order. Reorder layers to change z-order; toggle visibility to hide/show a node; toggle locking to prevent direct selection and geometry editing. Layer metadata is part of the immutable in-memory document, so changes are undoable through the editor history when committed. These new flags are not yet added to a canonical persisted layout schema; the legacy codec remains a lossless legacy-payload passthrough. Hosts must not assume visibility/lock state round-trips through legacy export/import until a versioned schema and migration are implemented. Hidden and locked nodes remain in the document and retain their IDs and domain bindings. Duplicating a node creates a visible, unlocked visual copy with a new editor ID and no domain entity binding.

The layer panel uses generic node kind and ID labels. Human-friendly naming, folders/groups, background/image assets, opacity, bulk layer operations and persistent asset references are intentionally deferred until their schema and asset lifecycle are defined.

## Object management and history

The shared editor exposes object rename, multi-object duplicate/delete, flat grouping/ungrouping, and local undo/redo. Object names are optional editor labels; component kind remains the extension dispatch key. Group IDs are editor-only flat visual grouping metadata, not nested domain relationships or operational aggregates. Group, ungroup, duplicate and delete commands commit atomically as one document revision. Duplicates receive new editor IDs, retain visual properties and display labels, reset visibility/locking to visible/unlocked, and deliberately clear domain entity bindings and group membership.

Toolbar actions are touch-accessible. Keyboard shortcuts: Ctrl/Cmd+D duplicates; Ctrl/Cmd+G groups; Ctrl/Cmd+Shift+G ungroups; Delete/Backspace deletes; Ctrl/Cmd+Z undoes; Ctrl/Cmd+Y redoes. Rename is available through the toolbar dialog. Hosts may supply `createEditorId(prefix)` for their own ID strategy; the local fallback generates session IDs and is not a durable business identifier.

Undo/redo is local snapshot history only. The host receives every resulting document through `onDocumentChanged`; it remains responsible for durable persistence and conflict handling. The object name and group metadata are currently in-memory editing fields and are not encoded by the legacy passthrough codec. Do not promise export/import round-trip until a versioned canonical schema is approved.

## Extension boundary

This is a generic fallback renderer, not a universal component renderer. POS, Dashboard and Restaurant extensions can register their own visual renderers through an immutable, editor-instance-scoped LayoutComponentRegistry. Inspectors, palettes, tools and domain validation remain extension/host responsibilities. The host owns persistence, IDs, authorization, tenant scope and server concurrency.

Arrange and resize operations change editor-node geometry only. They do not mutate domain entities or enforce Restaurant clearance, circulation widths, accessibility routes, walls, doors or table capacity; those remain Restaurant spatial-domain validations. The canvas does not own collaboration, realtime operational state, image/asset management, import/export UI or 3D rendering.

## Host-resolved asset previews (M14d)

The package exports LayoutAssetPreview and LayoutAssetPreviewResolver for
asset-library panels, palettes and inspector surfaces. Hosts inject an
authorization-aware resolver that resolves an exact immutable
LayoutAssetReference version and rendition ID to an ImageProvider. The widget
handles loading, missing/error and image states, supports custom builders and
re-resolves when the asset version or variant changes.

CachingLayoutAssetPreviewResolver provides a bounded LRU cache keyed by asset
ID, version and variant. Hosts must invalidate on permission changes and clear
the cache on logout or tenant/workspace changes. It caches provider futures,
not decoded ui.Image objects; Flutter ImageCache owns decoded image lifecycle.

Do not perform I/O inside LayoutNodePainter or CustomPainter. The current canvas
remains synchronous; image/background node rendering is a later milestone
requiring explicit pre-resolved snapshots, hit testing and lifecycle design.
