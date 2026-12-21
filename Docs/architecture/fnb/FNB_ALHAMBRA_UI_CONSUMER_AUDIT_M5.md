# F&B Alhambra UI consumer audit — M5

## Purpose

Apply the M4 ownership decision to real Restaurant and Kitchen consumers. The
canonical global design system is `packages/alhambra_ui`; generic visual
primitives use the `AH*` public API. Capability widgets keep domain semantics,
workflow composition and specialized behavior.

This milestone migrates verified one-to-one Restaurant wrappers at internal
call sites while preserving their public APIs as deprecated compatibility
adapters.

## Canonical primitives inspected

| Global primitive | Responsibility | F&B migration rule |
|---|---|---|
| `AHInlineNotice` | Neutral inline notice, optional leading/title/message/trailing and semantics | Use directly; layer domain-specific message/tone/action behavior in the owning capability. |
| `AHSectionSurface` | Neutral bordered/padded grouping surface | Use directly for generic surface chrome. |
| `AHInteractiveSurface` | Neutral selectable/tappable surface with focus, ink and tooltip behavior | Use directly; caller owns selection meaning and action. |
| `AHFilterChip` | Neutral selectable filter chip with optional count | Compose into capability filter bars; keep filter values/state in the capability. |
| `AHSearchField` | Neutral search input | Caller owns controller/query state, localization, debounce and search execution. |
| `AHStatusPill`, `AHStatusBadge`, `AHMetricChip` | Neutral status/metric atoms | Use directly when their sizing, styling and behavior fit; do not add renamed vertical aliases. |

## Verified internal migrations

| Previous F&B facade | Canonical primitive | Migrated consumers |
|---|---|---|
| `RestaurantInlineNotice` | `AHInlineNotice` | `RestaurantReservationQrScanGuidanceNotice`, `RestaurantReservationQrLinkExpiryNotice`, `RestaurantReservationQrActionFeedbackNotice`, `RestaurantEmptyState` |
| `RestaurantSectionSurface` | `AHSectionSurface` | `RestaurantSummaryStrip`, `RestaurantStatusCardSurface`, `RestaurantKitchenPressureCallout` |
| `RestaurantInteractiveSurface` | `AHInteractiveSurface` | `RestaurantOperationalInsightCard`, `RestaurantAttentionSignalStrip` |

The migrated widgets import `alhambra_ui` directly. Their tests now assert
the canonical global component in those migrated composites. Separate tests
for the legacy facades remain to protect compatibility behavior.

The old facade source files and public barrel exports remain in place with
`@Deprecated` guidance. Do not remove them until downstream import consumers
and migration evidence justify retirement.

## Capability-specific components retained

These are not renamed copies of a global atom and should remain capability
owned for now:

- `RestaurantStatusPill` maps `RestaurantServiceStatus` to a label, icon,
  semantic color and compact/standard presentation. The mapping is Restaurant
  policy, not a global design-system responsibility.
- `RestaurantIconBadge` accepts explicit foreground/background colors and
  padding. The current `AHStatusBadge` is a fixed-size tinted status marker;
  the APIs are not behaviorally identical.
- `RestaurantSignalChip` supports an optional icon, custom border, spacing and
  font weight. `AHMetricChip` requires an icon and has a different metric
  contract. Do not replace one with the other merely because both look like
  chips.
- `RestaurantMiniStat` groups a value, label and accessible semantic label;
  it is a small data-display composition, not a generic metric chip.
- `RestaurantFilterChipBar<T>` composes `AHFilterChip` with typed option
  values, counts and a caller-owned selection callback. Keep the filter domain
  and state in Restaurant.
- `RestaurantSearchField` adds controlled string-to-controller
  synchronization around `AHSearchField`. It owns no search backend or
  domain policy; assess whether this convenience belongs in a reusable
  controlled-input composite only after cross-capability consumer evidence.
- `RestaurantEmptyState` intentionally uses the inline `AHInlineNotice`
  layout with an optional trailing recovery action. It is not interchangeable
  with the centered full-screen `EmptyState`.
- `KitchenTicketActionFeedbackBanner` correctly uses `AHInlineNotice` while
  retaining ticket outcome semantics, live-region announcement and ticket
  undo/dismiss actions in Kitchen.
- `RestaurantStatusStyle` and Kitchen status color/icon resolvers remain
  capability-owned semantic mappings. They must not move into
  `alhambra_ui`.

## Compatibility and dependency rules

- Preserve the existing `ky_restaurant` and `ky_fnb_core` public barrels.
- Keep deprecated facades until external consumers have been traced; do not
  infer safe deletion from the in-repository test suite alone.
- New or migrated generic UI call sites use `AH*` components from
  `alhambra_ui` directly.
- Capability components retain their capability prefix/name when they add
  actual domain meaning or specialized behavior.
- No new F&B UI package is created by this milestone.

## Reuse and ownership

- `alhambra_ui`: neutral presentation primitives, visual tokens and generic
  component behavior.
- Restaurant/Kitchen: domain-state mapping, operator-facing workflow
  compositions, capability-specific interactions and labels.
- Host: authorization, trusted scope, persistence, routing and runtime
  composition.

## Validation

- Added/updated widget tests to distinguish direct `AH*` use from retained
  deprecated facade compatibility.
- No local Flutter/Dart executable is available in the authoring environment;
  formatter, analyzer and tests were not run locally.
- CI must validate the Restaurant package and relevant Kitchen/F&B consumers.
  No CI success is claimed before the corresponding workflow conclusions are
  available.
