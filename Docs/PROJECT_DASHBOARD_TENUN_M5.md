# Project Dashboard Tenun Migration — M5

Status: **Performance Overview migrated to host-composed Tenun charts; Visitor Analytics remains legacy**.

## Verified consumer

The project dashboard package contains two direct `fl_chart` consumers:

- `lib/dashboard/chart_section.dart` — Performance Overview line, pie and bar charts.
- `lib/dashboard/analytic_screen.dart` — Visitor Analytics line and device pie charts.

`DashboardContentWidget` composes both views. The module's prior `pubspec.yaml` was a generated skeleton with no dependencies despite imports from other packages.

## M5 implementation

The Performance Overview section now:

- uses the existing optional `alhambra_charts_tenun` integration and its `TenunDashboardView`;
- accepts a `TenunChartCatalog` from `DashboardContentWidget` rather than creating a chart engine, repository, or global service locator;
- leaves chart definitions and authorized data queries with the host analytics capability;
- displays an explicit host-integration prompt when no catalog is provided, rather than showing fabricated local chart data;
- removes its direct `fl_chart` dependency.

The project dashboard manifest declares the optional local Tenun integration package. The host must call `registerAlhambraTenunCoreCharts()` once during application startup and supply a catalog backed by its authorized project analytics query.

## Security and ownership

The host is responsible for principal, tenant and workspace scope. The catalog must return only definitions the current principal may view. Dashboard visibility is not authorization.

The project dashboard owns presentation only. The Tenun adapter owns Alhambra integration, Tenun owns chart semantics and rendering, and the host analytics capability owns query and metric definitions.

## Deferred work

Visitor Analytics still imports `fl_chart`; do not remove the legacy dependency from any host until that consumer and downstream imports have been migrated. Its hard-coded visitor metrics and sample data also need to be replaced by host-provided analytics read models.

The project dashboard package has pre-existing package-boundary gaps beyond this chart migration (including legacy imports from other modules). A complete standalone package validation requires resolving those declared dependency and ownership gaps; this milestone does not conceal or suppress them.

## Validation

Review the package dependency graph and run formatter, analyzer and tests in the actual workspace. The repository-wide package architecture guard remains authoritative; pre-existing violations are tracked separately and must not be suppressed to make this migration appear green.
