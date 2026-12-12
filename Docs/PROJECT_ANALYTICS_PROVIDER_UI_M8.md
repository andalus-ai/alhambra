# Project Analytics Provider UI — M8

## Scope

M8 connects the M7 typed analytics read model to the Project Dashboard's Visitor Analytics screen. The screen now renders host-provided metrics and comparisons, top pages, and device shares, with loading, empty, error and retry states. It also provides a date-range picker and refresh action.

## Composition

The host injects two independent optional ports:

- `ProjectAnalyticsProvider` returns the typed summary for a query.
- `TenunChartCatalog` supplies chart definitions for the Tenun dashboard view.

Neither port replaces the other. The Project Dashboard does not own analytics persistence, query execution, chart definitions, authorization or tenancy.

`DashboardContentWidget` accepts `analyticsProvider`, `analyticsTimeZone`, and `analyticsQueryFactory`. The query factory is required for non-UTC IANA timezones so the host can use its timezone database to translate selected calendar dates into a UTC half-open interval. The built-in query construction is intentionally limited to UTC; the UI does not guess timezone offsets or perform DST calculations.

## Security and correctness

The provider implementation must authenticate and authorize every read using trusted principal, tenant and workspace context. Do not pass client-selected tenant IDs as authority. UI visibility is not authorization.

The host query factory must return a `ProjectAnalyticsQuery` whose UTC interval represents the selected calendar dates in the supplied IANA timezone. The host remains responsible for calendar semantics, data freshness, aggregation and access filtering.

Metrics are rendered according to their explicit format. Positive/negative comparison indicators are shown only when supplied by the host; the UI does not infer whether a higher value is desirable.

## Validation

The focused workflow formats, analyzes and tests the migrated chart and analytics files. It uses the analyzer's normal exit behavior rather than treating SDK deprecation infos as fatal. The Flutter SDK currently reports `flutter/material.dart` as deprecated in favor of `material_ui`; this package retains the compatible import for its declared Flutter lower bound and tracks that SDK migration separately.

## Deferred

- A concrete production analytics provider and backend adapter.
- Export/report generation and drill-down routes.
- Additional chart-specific query orchestration beyond the existing Tenun catalog.
