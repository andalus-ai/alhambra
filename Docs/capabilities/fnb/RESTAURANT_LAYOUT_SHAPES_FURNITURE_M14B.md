# Restaurant shape and furniture catalog M14b

**Status:** implementation in draft PR, stacked on M14a asset metadata.

## Ownership and reuse

- `alhambra_layout_core` owns generic, Flutter-independent vector shape and
  composite-part contracts.
- Restaurant owns furniture vocabulary, categories and physical size presets.
- The shared editor/rendering layer interprets normalized paths and paints
  them; it does not own Restaurant operational semantics.
- The host owns custom asset ingestion, authorization, persistence, catalog
  distribution and version retention.

## Shape contract

`LayoutShapeDefinition` contains a stable `LayoutAssetReference`, display
name and immutable vector commands. Commands support move, line, quadratic
curve, cubic curve and close. Coordinates are normalized to the unit square
0..1, making the same geometry scalable across editor viewports and physical
placements without storing screen pixels.

`LayoutCompositeShapeDefinition` is a reusable composition of versioned
shape references. Each part has a normalized rectangle and rotation. Parts
must fit within the normalized parent bounds. Composite nesting is deliberately
not recursive in this milestone; this avoids cycles and unbounded expansion.

Validation rejects empty identities/names, paths not starting with moveTo,
missing or unexpected command coordinates, non-finite/out-of-range values,
invalid shape references and parts outside parent bounds.

## Restaurant furniture presets

The built-in catalog includes:

- Seating: chair, armchair, sofa, booth.
- Service: counter, bar counter, service station.
- Storage: storage cabinet.
- Divider: room divider.
- Decor: planter.

Each preset has a stable versioned asset reference, category, vector shape
reference and default width/height in millimetres. These dimensions are starter
defaults, not regulatory or manufacturer specifications.

The catalog is visual-only. A furniture preset does not create a Restaurant
table, seat, reservation, order, stock item or workforce assignment. Tables
and seats retain their canonical identity and continue through the existing
Restaurant placement factory and host command/persistence boundary.

## Import, custom authoring and compatibility

This milestone provides data contracts and built-in catalog entries only. It
does not yet provide an interactive shape drawing tool, SVG import, renderer
registration for every shape, binary storage, catalog synchronization or
migration of old asset IDs. Custom shapes must be registered through the host's
authorized, versioned asset pipeline before use.

Existing Restaurant spatial schema v1 remains unchanged. Later integration
should add an optional versioned asset reference alongside legacy string IDs,
with golden round-trip fixtures and a compatibility window rather than
reinterpreting existing identifiers.

## Verification

Tests cover path command validation, normalized coordinates, composite part
bounds, stable references and furniture preset dimensions/lookups.

Run from package roots:

- `dart test test/layout_shape_definition_test.dart` in
  `modules/tools/layout_core`
- `flutter test test/spatial/restaurant_furniture_catalog_test.dart` in
  `modules/fnb/ky_restaurant`
- `dart analyze` / `flutter analyze`
- `dart format --output=none --set-exit-if-changed lib test`

Tests are authored but not claimed as passing until CI executes them.
