# Dashboard module

ky_dashboard is an optional Flutter dashboard presentation package candidate under consolidation. It is not the reusable Home/Admin shell, an analytics backend, or a production-ready plugin.

## Current observed behavior

- Contains responsive dashboard screens, metric/stat cards, charts, product tables, data models and a Riverpod provider.
- dashboard_provider.dart synthesizes sales, transaction, product and customer data locally. These are demonstration values, not live business metrics.
- ky_dashboard.dart declares an empty library barrel; the test still imports the old Calculator scaffold API.
- The manifest retains generated starter metadata and declares only Flutter and fl_chart despite the broader source tree. It does not describe the full dependency graph.
- Legacy naming and file inconsistencies remain; resolve them only with consumer/import evidence.

## Ownership boundaries

- alhambra_ui owns reusable presentation primitives: DashboardMetric, DashboardMetricCard, DashboardMetricGrid and DashboardSection.
- HomeShell and AdminShell own application shell composition, navigation regions and layout selection.
- A dashboard feature owns its domain-specific metric mapping, filters and feature presentation.
- The host analytics/data capability owns queries, tenant/principal authorization, freshness and business metric definitions.
- Chart rendering is an adapter concern. Use the Tenun integration where composed by the host; do not add a second chart registry or analytics service.

## Composition

Dashboard content may be composed inside Home, Admin, a workspace, a vertical product or a standalone route. It is not mandatory for either shell. It must not fetch arbitrary tenant data, authorize itself, persist business records or define financial truth.

## Migration and verification

1. Trace imports, exports, routes, provider registrations and downstream consumers.
2. Separate sample fixtures from host-injected production data sources.
3. Replace untyped metric maps with immutable, typed presentation/read models at the feature boundary.
4. Reuse shared loading/empty/error presentation.
5. Test responsive constraints, loading/empty/error states, filtering and host authorization integration.
6. Correct the package barrel, manifest and tests together, then run formatting, analysis and focused package/host tests.

See [Dashboard capability architecture](../../../Docs/capabilities/dashboard/README.md), [reusable dashboard presentation M9](../../../Docs/REUSABLE_DASHBOARD_PRESENTATION_M9.md), [Tenun dashboard composition M3](../../../Docs/TENUN_DASHBOARD_COMPOSITION_M3.md), [legacy chart migration M4](../../../Docs/LEGACY_DASHBOARD_CHART_MIGRATION_M4.md) and [module catalog](../../README.md).
