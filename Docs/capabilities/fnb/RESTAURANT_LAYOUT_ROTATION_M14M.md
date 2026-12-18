# Shared canvas rotation integration (M14m)

## Delivered behavior

The shared `LayoutEditorCanvas` now renders a rotation affordance as part of
its existing selection overlay whenever the host supplies
`onRotationCommitted`. The affordance is positioned to the right of the
selected bounds and follows the same world-to-screen viewport transform.

The existing canvas scale gesture recognizer arbitrates rotation, resize, move,
pan and pinch interactions. Rotation begins only when the selected-set handle
is hit. It rotates around the selected bounds center, not around the handle
itself. This avoids nested competing pan/scale recognizers and keeps the
interaction inside the established canvas pointer pipeline.

## Transaction contract

`LayoutRotationChange` is an immutable callback payload containing selected
editor node IDs, the base document revision, start and end angles, and whether
the payload is a transient preview. Its `deltaDegrees` is the shortest signed
rotation across the zero-degree boundary. Preview callbacks are transient; the
canvas emits one committed change at pointer-up. Semantic increase/decrease
actions emit one committed 1-degree adjustment and bypass pointer snapping.

The host validates the selected IDs and base revision, maps the delta to its
extension-owned transform representation, and persists one atomic operation.
The canvas does not mutate node geometry or opaque extension properties and
does not create host history entries for previews.

## Scope and constraints

- Single node and multi-selection use the same shared handle.
- The host supplies the currently displayed selection angle through
  `rotationDegrees`; hosts should provide a common effective angle for the
  selection and define policy for mixed-angle selections.
- The host owns applying the change to image placement or other extension
  properties, preserving crop/calibration/asset identity and unrelated metadata.
- No canonical document schema or Restaurant spatial schema change.
- No new viewport, canvas, pointer router or parallel transform engine.
- The rotation handle is omitted when no host commit callback is provided.

## Validation

Tests cover transaction immutability, shortest signed delta, invalid selection
IDs, canvas handle interaction, preview/commit separation and the no-host
callback boundary. Flutter formatting, analysis and widget tests must run in
CI; no local SDK execution is claimed.
