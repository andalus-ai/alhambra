# Tenun Dashboard Composition — M3

Status: **dashboard presentation component and host integration contract added**.

## Goal

M2 introduced `alhambra_charts_tenun` as the optional Alhambra adapter for
Tenun. M3 adds a responsive dashboard composition so product hosts can place
curated charts in an operational dashboard instead of routing every user to a
generic chart browser.

## What changed

- `TenunDashboardView` renders a bounded catalog response as a responsive
  one-, two-, or three-column chart grid.
- It reuses `TenunChartCatalog` and `TenunChartDefinition`; it does not add
  another chart model, registry, analytics service, or persistence layer.
- It supports loading, empty, and recoverable error states.
- The host controls the catalog query and remains responsible for tenant and
  principal authorization, data freshness, and chart selection.
- The existing `TenunChartsPlugin` and `TenunChartsView` remain available as
  the full chart-library browser. A dashboard host can embed
  `TenunDashboardView` in its own dashboard route or workspace composition.
- The legacy `design_system/components/dashboard/widgets/gchart/` tree is
  retained as a compatibility surface pending consumer migration. It is not
  the preferred implementation for new chart compositions.

## Host usage

Register the required Tenun chart bundles once during application startup,
then inject the host's authorized analytics query:

```dart
import 'package:alhambra_charts_tenun/alhambra_charts_tenun.dart';

void main() {
  registerAlhambraTenunCoreCharts();
  runApp(const ProductApp());
}

final dashboardCharts = TenunChartCatalogAdapter(
  query: ({required limit}) => analytics.readDashboardCharts(limit: limit),
);

// In the host-owned dashboard route:
TenunDashboardView(
  catalog: dashboardCharts,
  limit: 9,
  chartHeight: 220,
)
```

The example above is an integration shape: `analytics` is a host-owned
service, not a dependency supplied by Alhambra. The host should return only
chart definitions authorized for the current principal and tenant.

## Migration policy

Do not bulk-rewrite the 41 legacy chart samples in one change. Before replacing
a legacy dashboard chart, map its actual consumers, data source, chart
configuration and interaction behavior. Migrate one composition at a time,
preserve a compatibility import where consumers still depend on the old
surface, and remove legacy files only after consumer and test evidence shows
they are unused.

## Validation

The package CI workflow remains the source of executable validation. M3 adds
widget tests for the empty and error states. A consuming product should also
run a host-level smoke test with its actual authorized analytics adapter and
the exact Tenun chart bundles it registers.
