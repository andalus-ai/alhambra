# Kitchen status and metric primitive alignment — M7

## Decision

Kitchen now uses the canonical `AH*` design-system primitives directly for neutral status markers, status pills and icon-and-label metric chips. The deprecated `FnbStatusBadge`, `FnbStatusPill` and `FnbMetricChip` adapters remain available in `ky_fnb_core` for downstream compatibility, but no Kitchen widget should add new usages.

## Migrated Kitchen composites

The following Kitchen widgets now compose global primitives:

- `KitchenStationLoadCard`: `AHStatusBadge`, `AHStatusPill` and `AHMetricChip`.
- `KitchenTicketCard`: `AHStatusBadge`, `AHStatusPill` and `AHMetricChip`.
- `KitchenTicketDetailPanel`: `AHStatusBadge`, `AHStatusPill` and `AHMetricChip`.
- `KitchenStationBoardSummaryStrip`: `AHMetricChip`.
- `KitchenPacingStrip`: `AHMetricChip`.
- `KitchenServiceAlertPanel`: `AHMetricChip`.
- `KitchenDispatchPanel`: `AHMetricChip`.
- `KitchenRecipeProductionPanel`: `AHStatusBadge` and `AHMetricChip`.
- `KitchenRecipeProductionTile`: `AHStatusBadge`, `AHStatusPill` and `AHMetricChip`.

Only imports and visual primitive composition changed. Ticket dispatch, ticket state, recipe production, station selection, alert prioritization and operator actions remain unchanged.

## Capability-owned behavior retained

- `kitchenStatusColor` and `kitchenStatusIcon` continue to map `FnbServiceStatus` into Kitchen-specific visual meaning. The global primitives render caller-supplied presentation; they do not own service semantics.
- Ticket timing labels remain derived from ticket stage/due-time rules and are displayed through `AHStatusPill`.
- `KitchenTicketActionFeedbackBanner` remains a Kitchen composite over `AHInlineNotice`, retaining outcome semantics, live-region announcement, undo and dismiss actions.
- `KitchenStationPressureCallout` remains a workflow callout with its own station-selection action and accessibility label; it is not a generic status badge.
- Recipe production and service-alert panels remain domain-facing composites; their metrics use neutral `AHMetricChip` atoms without moving domain logic into `alhambra_ui`.

## Compatibility

- `ky_fnb_core` keeps the deprecated F&B wrapper classes and their original public constructors/exports for existing downstream imports.
- No wrapper is deleted or renamed in this milestone.
- No ticket, station, recipe, alert, dispatch, serialized, persistence, route or provider contract changes.
- `ky_kitchen` adds a direct dependency import on `alhambra_ui` only in widgets that use its public primitives; its existing F&B domain model dependency remains.

## Validation added

- Station board widget tests assert direct `AHMetricChip` composition and status marker composition in station load cards.
- Ticket queue and detail widget tests assert `AHStatusBadge`, `AHStatusPill` and `AHMetricChip` composition.
- Kitchen pacing and service alert widget tests assert direct `AHMetricChip` composition.
- A repository source sweep of `modules/fnb/ky_kitchen/lib/src/widgets` found no further uses of the deprecated `FnbStatusPill`, `FnbStatusBadge` or `FnbMetricChip` wrappers after this migration.

## Reuse and ownership

- `packages/alhambra_ui` owns domain-neutral status badge, status pill and metric chip rendering.
- Kitchen owns service status mapping, ticket timing, station pressure, recipe-production meaning and workflow composites.
- `ky_fnb_core` remains a compatibility facade; deprecated wrappers are retained only for downstream source compatibility.
- Host owns trusted scope, authorization, persistence lifecycle, routing, plugin activation and concrete adapters.

## Validation status

Source-level review and tests were updated. Flutter formatter, analyzer and widget tests must be confirmed by GitHub Actions; no local Flutter/Dart runtime is available in the authoring environment, so no local test success is claimed.