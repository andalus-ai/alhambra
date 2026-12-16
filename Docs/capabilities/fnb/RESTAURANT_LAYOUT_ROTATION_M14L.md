# Shared rotation handle and precision transforms (M14l)

## Scope

M14l adds a reusable, host-positioned rotation handle to the shared Flutter
layout editor. It reuses the editor's existing selection overlay placement and
host document/history boundary; it does not introduce a second canvas,
viewport, transform engine or persistent geometry schema.

## Interaction contract

- The host positions `LayoutRotationHandle` above the selected node/group
  bounds and supplies the selection center in global screen coordinates.
- Pointer angle is measured around that center with `atan2`; viewport zoom
  does not change the resulting degree value.
- The shared snap policy supports configurable angular increments and a
  threshold. Defaults are 15-degree increments and a 2-degree snap threshold.
- Pointer movement emits transient preview angles. Pointer-up emits one
  committed angle; the host applies it as one atomic document/history update.
- Semantic increase/decrease actions provide an accessible keyboard/switch
  control path using a configurable 1-degree step by default.
- Angles normalize to [0, 360); shortest signed angular deltas handle crossing
  the zero-degree boundary.

## Ownership and integration

The shared widget is presentation and gesture input only. The host remains
responsible for mapping the angle to a selected node or group, validating
selection/revision, applying the transform to the correct extension-owned
properties or future generic transform contract, and committing one undo step.
For image nodes, preserve crop, calibration, fit, opacity, flips and immutable
asset identity/version when changing rotation. Do not infer rotation from
physical calibration or modify Restaurant floor scale.

This milestone intentionally does not add rotation to `LayoutNode` or alter
the canonical document codec. A host can compose the handle with the existing
selection overlay while the shared generic rotation persistence contract is
evaluated separately.

## Validation

Tests cover normalization, shortest signed deltas, snap threshold behavior,
center-relative pointer math, invalid settings, preview/commit lifecycle and
semantic angle adjustment. Flutter format, analysis and widget tests must run
in CI or a Flutter-enabled checkout; no local SDK execution is claimed.
