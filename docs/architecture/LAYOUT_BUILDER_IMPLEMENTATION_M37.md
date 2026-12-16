# Layout Builder M37 — Direct gesture identity validation

## Audit finding

M36 made composite encoding and the higher-level immutable editing operations
reject unnormalized definitions. The catalog-backed canvas interaction also
receives definitions through LayoutShapeCatalogSnapshot, which requires
stable part IDs. However, LayoutCompositePartGesture is exported as a
public primitive and could be constructed directly with a legacy definition.
Its previous constructor validated geometry but did not enforce stable IDs.

## Change

- Validate the composite definition at gesture construction.
- Reject missing, blank and duplicate part IDs before pointer interaction starts.
- Preserve existing IDs through move, resize and rotation.
- Keep ID allocation outside the shared editor package. Hosts normalize legacy
  data explicitly and supply fresh IDs through existing add/duplicate/paste APIs.

## Ownership

No new identity abstraction, generator, asset store, canvas or host adapter is
introduced. alhambra_layout_shape continues to own the composite model;
alhambra_layout_shape_editor owns gesture validation and editing; hosts
own legacy normalization policy and globally unique ID generation.

## Verification

Regression tests cover legacy parts with no ID, blank IDs, duplicate IDs and
existing gesture operations preserving stable IDs. The repository's pinned
Dart/Flutter formatter, analyzer and package test suite must run in CI before
this milestone is treated as runtime-verified.
