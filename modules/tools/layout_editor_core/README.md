# Alhambra Layout Editor Core

Framework-neutral interaction primitives for 2D layout editors. This package
depends on alhambra_layout_core and does not depend on Flutter, Riverpod or
any vertical domain.

## Included

- LayoutViewport: world/screen coordinate conversion, pan and anchor-preserving
  zoom with configurable scale bounds.
- EditorSelection: single/multi-selection state and selected-node bounds.
- LayoutSnapSettings: optional grid snapping for points and rectangle origins.
- LayoutAlignmentSnapper: threshold-based alignment of selected bounds to unselected node edges/centers, returning transient world-space guides.
- LayoutGesture: transient move/resize drafts, cancellation and one-shot
  completion suitable for a single LayoutDocumentHistory.commit.

## UI adapter responsibilities

A Flutter/editor adapter owns pointer and touch events, hit testing, rendering,
accessibility semantics, keyboard shortcuts, selection handles, alignment-guide
presentation and frame scheduling. It should update a gesture draft during
pointer movement and commit once at gesture completion, never commit per frame.

This package deliberately does not define restaurant floors/tables/seats,
POS catalog widgets, dashboard widgets, persistence, collaboration, realtime
operational state, or 3D rendering. Smart alignment is editor feedback only;
physical clearance and placement constraints remain vertical-domain concerns.
