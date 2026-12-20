# F&B design-system extraction — M4

## Goal

Consolidate neutral surface rendering in the existing shared design system
without introducing a competing card abstraction or moving Restaurant/Kitchen
domain behavior into the UI package.

## Audit decision

The repository already contains `DashboardMetricCard`, `DashboardMetricGrid`
and `AlhambraCard`. M4 deliberately does not add another generic metric-card
or card registry:

- `DashboardMetricCard` remains the neutral dashboard metric composition.
- `AlhambraCard` remains the general card with optional header and footer.
- Restaurant metric cards retain Restaurant status semantics, trend meaning
  and their existing metric model.
- Kitchen station cards retain station queue and service-status semantics.

The repeated low-level surface behavior was a separate concern and did not
have a reusable shared primitive.

## Shared primitives

- `AHSectionSurface`: theme-aware neutral section chrome, border, radius and
  padding.
- `AHInteractiveSurface`: neutral tappable/selectable surface, ink behavior,
  selected border treatment, tooltip and button/selected semantics.

## F&B compatibility

- `RestaurantSectionSurface` delegates to `AHSectionSurface`.
- `RestaurantInteractiveSurface` delegates to `AHInteractiveSurface`.
- `RestaurantStatusCardSurface` remains F&B-owned because it maps a
  Restaurant status presentation style into surface colors and focus state.
- Restaurant and Kitchen cards, panels, filters, queues and status mappings
  remain in their owning capability packages.

The wrappers preserve existing constructor names and defaults for source
compatibility. New cross-capability surfaces should import `alhambra_ui`
directly and use the `AH*` API.

## Validation

Shared primitive tests cover custom surface styling, selection semantics,
tooltip and callbacks. Existing Restaurant widget tests continue to exercise
the compatibility facades. Tests are authored but must not be reported as
passing until CI executes them.
