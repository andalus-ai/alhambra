# F&B Unified Design-System Extraction — M9 Section Header

## Audit

The source audit found two compact section-heading implementations with a shared neutral layout contract:

- `RestaurantSectionHeader` supports optional leading icon, title, subtitle and trailing widget/label with theme-aware typography.
- `POSSwitchSectionHeader` presents a constrained title and trailing count label with ellipsis behavior.

The shared package already has `DashboardSection`, `WorkspaceHeader`, and `AHInlineNotice`. They are not substitutes: DashboardSection composes a title/description with a content child; WorkspaceHeader carries workspace lifecycle status/version; AHInlineNotice is a feedback surface.

## Shared primitive

Add `AHSectionHeader` as an atomic layout/presentation primitive:

- title with optional leading widget and subtitle;
- optional trailing widget;
- caller-overridable text styles;
- title/subtitle line limits and ellipsis;
- configurable leading/trailing spacing;
- theme-aware neutral defaults.

It owns no labels, status mapping, counters, navigation, domain state, or actions.

## Consumer migration

- `RestaurantSectionHeader` remains a compatibility facade and retains icon, trailing-label and Restaurant-facing API.
- `POSSwitchSectionHeader` remains a compatibility facade and retains its BoxConstraints and count-label API.
- `RestaurantCardHeader` remains an F&B composite because it combines `AHIconBadge`, title/subtitle rules, and operating-card trailing controls; it is not the same contract as a compact section heading.
- Empty states are not extracted in this milestone: `alhambra_ui` already provides `EmptyState`, and F&B's `RestaurantEmptyState` already uses `AHInlineNotice` for its action-bearing inline/filter-empty presentation. Commerce dashboard's message-only empty label has a distinct lightweight contract. Avoid another empty-state primitive.

## Validation

Widget tests cover leading/title/subtitle/trailing composition, style overrides, title truncation, and title-only usage. Tests are authored; no local Flutter test or analyzer run is claimed.
