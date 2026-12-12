# Project Dashboard

Optional dashboard presentation module for Alhambra project capabilities.

The module owns project dashboard presentation only. It does not own analytics
storage, authorization, chart definitions, or a chart rendering engine.

## Chart integration

The Dashboard page accepts a host-provided `TenunChartCatalog` through
`DashboardContentWidget(chartCatalog: ...)`. The host adapts its authorized
analytics query with `TenunChartCatalogAdapter` and returns only chart
definitions visible to the current principal, tenant, and workspace.

```dart
final catalog = TenunChartCatalogAdapter(
  query: ({required limit}) =>
      projectAnalytics.readDashboardCharts(limit: limit),
);

DashboardContentWidget(chartCatalog: catalog)
```

The host must register the standard Tenun chart bundle once during application
startup, before constructing chart views:

```dart
registerAlhambraTenunCoreCharts();
```

The dashboard module does not register process-global Tenun chart bundles
during widget construction or plugin activation.

When no catalog is supplied, the Dashboard page displays an integration
prompt. It does not substitute hard-coded or fabricated analytics data.

## Typed analytics read model

The optional `ProjectAnalyticsProvider` supplies a typed visitor analytics overview
through `ProjectAnalyticsQuery`. The contract covers metrics and comparison
metadata, top-page rows, device shares, and an explicit UTC reporting window.
The host must enforce principal/tenant/workspace authorization and interpret
the requested IANA timezone. See [M7 read-model contract](../../../Docs/PROJECT_ANALYTICS_READ_MODEL_M7.md).

The provider contract is separate from `TenunChartCatalog`: the latter
continues to supply Tenun chart definitions and rendering configuration.

`DashboardContentWidget` accepts both `analyticsProvider` and `chartCatalog`.
The Visitor Analytics screen renders host-supplied metric cards, comparison
metadata, top-page rows and device shares, with loading, empty, error and retry
states. Date selection requests a half-open reporting window. For non-UTC IANA
timezones, the host must supply `analyticsQueryFactory` so calendar boundaries
are converted with the host's timezone database; the UI does not guess offsets.
The host still owns authorization, tenant/workspace filtering and data freshness.
See [M8 provider UI](../../../Docs/PROJECT_ANALYTICS_PROVIDER_UI_M8.md).

## Ownership boundaries

- Project Dashboard owns dashboard composition and presentation.
- The host analytics capability owns chart queries, metric definitions, and
  authorization.
- `alhambra_charts_tenun` owns Alhambra's optional Tenun presentation adapter.
- Tenun owns chart configuration semantics and rendering.
- Project Management, Gantt, and Scrumboard remain independent project
  capabilities.

## Migration status

The Dashboard page's Performance Overview charts now use the Tenun catalog.
Both Performance Overview and Visitor Analytics now use the shared host-provided Tenun catalog. The module no longer imports `fl_chart` or ships fabricated chart/visitor metrics. Hosts must supply authorized chart definitions; KPI cards, page tables and time-range queries now render from the optional typed host provider; no metrics are fabricated.
