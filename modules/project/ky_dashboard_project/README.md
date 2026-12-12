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
The separate Visitor Analytics page still contains legacy `fl_chart` widgets
and is intentionally deferred to the next migration step. Do not remove
`fl_chart` from the host application until all remaining consumers and
downstream imports have been audited.
