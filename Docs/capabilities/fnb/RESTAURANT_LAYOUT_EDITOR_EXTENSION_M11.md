# Restaurant Layout Editor Extension — M11

## Objective

Prove that the shared `alhambra_layout_editor` package can be consumed by a
real vertical without copying its canvas or interaction mechanics.

## Delivered

- `ky_restaurant` depends on the optional shared Flutter editor package.
- `RestaurantLayoutComponentRegistry.fromDocument` registers renderers for all
  current Restaurant spatial kinds: table, wall, door, window, furniture,
  obstacle and label.
- Table rendering resolves the canonical `RestaurantTable` through
  `LayoutNode.domainEntityId`, displays the table code and seat markers, and
  keeps unresolved references visibly diagnostic.
- Wall, door, window, furniture and obstacle have distinct visual treatments.
- Rotation is applied around each object's centre from the existing
  `rotationDegrees` extension property.
- `RestaurantLayoutEditorCanvas` composes the shared canvas with the
  Restaurant registry. It does not duplicate selection, gestures, viewport
  mechanics or local history.
- The wrapper fits area-local millimetre geometry to the available viewport.
  The shared canvas now accepts a host-provided initial scale, minimum scale
  and translation; defaults preserve existing consumers.
- Focused renderer and widget composition tests are added.
- Package README, F&B agent rules and documentation index are updated.

## Ownership and invariants

- `ky_restaurant` owns spatial meaning and Restaurant renderers.
- `alhambra_layout_editor` owns the canvas, selection, pan/zoom, movement and
  local editing history.
- `alhambra_layout_core` owns neutral document and geometry contracts.
- Table visual node IDs are not table IDs. Semantic links use
  `domainEntityId`.
- Restaurant world geometry remains millimetres. Device pixels are never
  written into the spatial document.
- The host owns floor/area navigation, draft persistence, validation,
  tenant/auth scope, durable revisions and publishing.

## Explicitly not included

No component palette, property inspector, add/delete/duplicate commands,
resize/rotation handles, layer manager, asset picker, image/background editor,
calibration, import/export, customer table selection, live operations overlay,
3D or camera/AI monitoring. Those remain later milestones.

## Validation status

- Added tests for registry coverage, canonical table identity and widget
  composition/area fitting.
- No Dart/Flutter SDK is available in this execution environment. Formatting,
  dependency resolution, analysis and tests have not been run here; CI and
  owning-workspace verification are required before merge.
