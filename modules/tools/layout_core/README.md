# Alhambra Layout Core

Pure-Dart primitives shared by layout-capable modules.

## Scope

This initial package provides framework-neutral point, size, and rectangle
value objects in logical layout units. It deliberately does not depend on
Flutter, Riverpod, POS, Dashboard, F&B, or Restaurant packages.

## Compatibility boundary

The current legacy POS-oriented component serializer stores geometry as
scalar `x`, `y`, `width`, and `height` fields. The new value objects do
not define or change a persisted document format. A later compatibility codec
must map those existing scalar fields explicitly and preserve current defaults.

Flutter presentation values (colors, borders, padding, shadows and radii) remain
outside this package. Domain entity identity and live operational state also
remain outside the shared geometry layer.

## Validation

Value objects can be constructed as immutable values. Call `validated()`
at trust boundaries to reject non-finite coordinates and invalid dimensions.
Rectangle and size dimensions may be zero but cannot be negative.
