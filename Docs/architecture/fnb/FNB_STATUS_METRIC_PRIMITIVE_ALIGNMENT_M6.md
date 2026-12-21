# F&B status and metric primitive alignment — M6

## Decision

M6 moves the neutral rendering of Restaurant's service-status pill to the canonical `AHStatusPill` in `packages/alhambra_ui`. Restaurant remains the owner of the meaning and presentation mapping for `RestaurantServiceStatus`.

The shared primitive now supports two additive presentation options:

- `showBorder` can disable the default outline for callers whose established treatment is borderless. It defaults to `true`, preserving all existing call-site rendering.
- `textStyle` lets a capability select an established density/typography variant while the primitive continues to own the common pill layout, clipping, icon spacing and decoration.

These are generic options, not Restaurant-specific flags. Existing callers that omit them retain the original behavior.

## Restaurant migration

`RestaurantStatusPill` now composes `AHStatusPill` and continues to own:

- `RestaurantServiceStatus` to foreground/background/icon mapping;
- the default status label and caller label/icon overrides;
- compact versus standard padding, icon sizing, spacing and typography.

The Restaurant status resolver remains in the Restaurant package. It is not moved into `alhambra_ui`, and no generic component is taught Restaurant business semantics.

The `RestaurantStatusPill` constructor and public barrel export are unchanged. The component continues to accept `status`, optional `label`, optional `icon` and `compact`.

## Other component decisions

The M5 capability-specific classifications remain valid after inspecting the current implementations:

- `RestaurantIconBadge` is padding-driven and accepts explicit foreground and background colors. `AHStatusBadge` has a fixed square size and a status-marker contract; replacing it would change layout behavior.
- `RestaurantSignalChip` permits no icon, an optional border, custom spacing, padding and font weight. `AHMetricChip` requires an icon and imposes its metric-chip visual contract. No migration is made.
- `RestaurantMiniStat` composes value, label and a single accessible semantic announcement. It is a data-display composite, not an icon metric chip.
- `RestaurantMetricCard` is a domain-facing composite containing metric meaning, detail, trend, status mapping and accessible summary. It should not be flattened into an atom.
- `RestaurantProgressBar` uses the Restaurant status resolver and Flutter's progress semantics; it remains capability-owned.

No additional shared component or F&B UI package is introduced.

## Validation added

- `alhambra_ui/test/status_components_test.dart` covers the new borderless and typography override behavior while retaining the existing default appearance and truncation tests.
- `ky_restaurant/test/widgets/restaurant_status_styles_test.dart` covers delegation to `AHStatusPill`, compact/standard settings and Restaurant label/icon overrides.

## Reuse and ownership

- `packages/alhambra_ui` owns neutral pill rendering and additive generic presentation options.
- Restaurant owns service-status meaning, visual mapping and status-specific defaults.
- `ky_fnb_core` remains the shared vocabulary compatibility owner; it does not acquire a second UI implementation.
- The host retains persistence, authorization, trusted scope, routing and runtime composition.

## Compatibility

- `AHStatusPill` defaults are unchanged: outlined border and theme `labelSmall` typography remain the default.
- `RestaurantStatusPill` keeps its constructor and public export.
- No existing caller is required to adopt the new options.
- No serialized data, routes, providers or persistence formats change.

## Validation status

Source-level review confirms the Restaurant widget delegates neutral rendering to the public `AHStatusPill` API and retains its existing status resolver. Flutter formatter, analyzer and tests must be confirmed by GitHub Actions; no local Flutter/Dart runtime is available in the authoring environment, so no local test success is claimed.