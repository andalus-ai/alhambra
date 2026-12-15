# Shared Layout Editor Roadmap — M9+

## M9 — Flutter canvas foundation

Delivered in this milestone: optional Flutter package, host-scoped renderer
registry, generic node canvas, selection, drag move, grid background and focused
tests.

## M10 — Viewport and input ergonomics

- Pan and zoom controls backed by `LayoutViewport`, including anchor-preserving
  pinch zoom and bounded scale.
- Touch-first hit testing, larger handles and mobile-friendly tool controls.
- Desktop pointer precision, keyboard shortcuts and focus semantics.
- Accessible selection and command announcements.
- Ensure pointer deltas are converted from screen space to world space.

## M11 — Editing commands and geometry

- Resize handles, rotation, multi-select marquee and grouping.
- Alignment/distribution guides and configurable smart snapping.
- Explicit command model for add, duplicate, delete, reorder and undo/redo.
- Keep each completed gesture as one history transaction.

## M12 — Extension authoring

- Component catalog/palette contribution API.
- Property inspector contribution API and schema validation.
- Layer/z-order model and visibility/lock controls.
- Extension lifecycle, scoped registration and compatibility diagnostics.

## M13 — Assets and backgrounds

- Asset metadata and custom shape definitions.
- Image, vector and raster backgrounds with calibration.
- Safe import/export and versioned asset references.

## M14 — Host integration

- Restaurant extension for tables, seats, walls, doors, windows, furniture,
  counters and service stations.
- POS catalog and Dashboard extensions consume the same canvas package.
- Draft/publish persistence and revision reconciliation remain host-owned.

## Later

- Optional 3D projection/viewer.
- Operational overlays and realtime status feeds.
- Webcam integration and AI observations only through explicit, permissioned
  host capabilities; never make camera access a dependency of the editor core.
