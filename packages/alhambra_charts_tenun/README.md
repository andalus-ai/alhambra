# Alhambra Tenun Charts

Optional Alhambra plugin integration for the [Tenun Flutter charting library](https://pub.dev/packages/tenun).

This package integrates Tenun; it does **not** implement or fork a chart engine.

## Dependency and ownership

- `tenun` is the selected Apache/free-tier charting surface and brings in
  `tenun_core` as its core dependency.
- The package uses Tenun's public `package:tenun/tenun.dart` API. It does not
  import Tenun's transitive `tenun_core` dependency directly.
- `tenun_pro` is a separate commercial add-on. It is deliberately not a
  dependency of this package. A host that has the required commercial rights
  can compose a separate Pro integration.
- `tenun_3d_core` is also optional and is not pulled into ordinary Alhambra
  apps. Its current bar3d implementation has platform setup requirements
  (Android loopback HTTP cleartext permission, iOS embedded-view configuration,
  and a web model-viewer script); hosts must opt in and validate those
  requirements for their deployment targets.

See the published [Tenun API](https://pub.dev/documentation/tenun/latest/),
[Tenun Core API](https://pub.dev/documentation/tenun_core/latest/),
[Tenun Pro API](https://pub.dev/documentation/tenun_pro/latest/), and
[Tenun 3D Core API](https://pub.dev/documentation/tenun_3d_core/latest/).

## Host setup

Register only the standard chart bundle(s) the host needs, once during app
startup, before constructing chart views:

```dart
import 'package:alhambra_charts_tenun/alhambra_charts_tenun.dart';

void main() {
  registerAlhambraTenunCoreCharts();
  runApp(const MyApp());
}
```

The plugin does not register bundles during `activate`: Tenun's chart registry
is process-global and cannot be safely treated as a plugin-owned resource that
is removed during Alhambra plugin deactivation.

## Host data port

The host implements `TenunChartCatalog` or uses
`TenunChartCatalogAdapter` to adapt its authorized analytics/reporting query.
Return only charts the current principal and tenant may view. Alhambra's
navigation visibility and plugin capability declaration are not authorization.

```dart
final catalog = TenunChartCatalogAdapter(
  query: ({required limit}) => analytics.readChartDefinitions(limit: limit),
);
final plugin = TenunChartsPlugin(catalog: catalog);
```

The adapter enforces a bounded page size, unique stable IDs, immutable result
lists, and recursively immutable JSON-compatible chart payloads. Tenun remains
the source of truth for chart configuration semantics and rendering.

## Plugin composition

Select `TenunChartsPlugin` in the host's compiled plugin bundle. The plugin
contributes one main-workbench view and one management navigation entry. It
does not create a new lifecycle, router, data repository, or analytics domain.

## Package validation

Run from this package directory:

```sh
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```

The host workspace must also run the repository package-architecture checks.

## Dashboard composition

Use `TenunDashboardView` when the host wants a curated responsive chart grid
inside its own dashboard route or workspace. It reuses the same
`TenunChartCatalog` as the chart browser; the host remains responsible for
tenant/principal authorization and for returning the chart definitions relevant
to that dashboard.

```dart
TenunDashboardView(
  catalog: dashboardCharts,
  limit: 9,
  chartHeight: 220,
)
```

See [Tenun Dashboard Composition M3](../../Docs/TENUN_DASHBOARD_COMPOSITION_M3.md)
for the migration contract and legacy chart compatibility policy.

## Legacy dashboard migration

For transitional migration only, `LegacyChartConfigAdapter` converts the
supported subset of old GChart maps into native `TenunChartDefinition`
payloads. It rejects unknown/advanced options instead of silently dropping
them. New code should construct Tenun JSON directly.

See [Legacy Dashboard Chart Migration M4](../../Docs/LEGACY_DASHBOARD_CHART_MIGRATION_M4.md)
for supported input shapes and the deferred legacy-removal policy.
