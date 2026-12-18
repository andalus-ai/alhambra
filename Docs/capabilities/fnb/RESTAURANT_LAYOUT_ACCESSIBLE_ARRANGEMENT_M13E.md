# Restaurant accessible editing and arrangement M13e

**Status:** Restaurant integration contract and widget coverage added; shared editor mechanics already exist on `main`.

## Reuse decision

M13e does not introduce a Restaurant-specific arrangement engine. The shared
`alhambra_layout_editor` canvas already owns:

- Shift+tap multi-selection and group movement.
- Single-node and group-corner resizing.
- Align left/right/top/bottom and horizontal/vertical centering.
- Equal-gap horizontal/vertical distribution (three or more nodes).
- Grid movement snapping, smart alignment snapping and transient guides.
- Keyboard commands when the canvas has focus:
  Ctrl/Cmd+Shift+L/C/R/T/M/B and Ctrl/Cmd+Shift+H/V.
- A semantic canvas description, touch-sized resize hit targets and a
  touch-friendly visible arrange toolbar.

Restaurant contributes only its namespaced renderers and millimetre-aware
viewport wrapper. It must continue to use `RestaurantLayoutEditorCanvas`
rather than copying gestures, selection, history or arrange algorithms.

## Coordinate and identity invariants

- Restaurant document geometry and all arrange results remain in millimetres.
  The wrapper converts through the shared viewport; no screen-pixel values are
  written back to the spatial document.
- Alignment/distribution changes visual placement geometry only. They do not
  change table capacity, seat IDs, table identity, reservation references or
  other operational records.
- The host receives the changed `LayoutDocument`, converts it through
  `RestaurantLayoutDocumentAdapter`, validates the complete draft and
  persists through its revision-checked command boundary.
- The editor's local history is not a durable audit log. Host persistence,
  authorization, optimistic concurrency and audit remain outside the widget.

## Accessibility and responsive behavior

- The canvas semantic description must remain available in Restaurant
  composition; hosts should expose an accessible name/instructions for the
  editor region in the surrounding screen.
- Arrange toolbar actions remain visible, labeled controls and are the primary
  touch path. Keyboard shortcuts are additive, not mandatory.
- Numeric inspector fields remain available as a non-drag alternative for
  geometry changes.
- Host composition should place the inspector beside the canvas on wide
  screens and in a bottom sheet/drawer on narrow screens without removing
  access to canvas controls.
- Do not claim complete screen-reader object navigation or full keyboard
  operability solely from the canvas-level semantic description. Individual
  node semantics, accessible multi-select/layer navigation and focus-order
  audits remain explicit follow-up work.

## Verification

Restaurant widget coverage verifies that the shared canvas semantic
description survives Restaurant composition and that a shared arrange command
updates the Restaurant editor document in millimetres. The shared editor's
own test suite remains responsible for the full matrix of alignment,
distribution, group resize, snapping and keyboard shortcut behavior.

Run from the owning package/workspace:

- `flutter test test/spatial/restaurant_layout_accessible_arrangement_test.dart`
- `flutter analyze`
- `dart format --output=none --set-exit-if-changed test/spatial/restaurant_layout_accessible_arrangement_test.dart`

Tests authored in this change are not claimed as passing until CI executes them.
