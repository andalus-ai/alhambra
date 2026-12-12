# Dashboard capability

**Owner:** optional dashboard feature composition and domain-specific metric presentation.

Dashboard is a feature contribution, not the reusable Home/Admin shell, analytics backend, or a mandatory dependency. Hosts may compose dashboard content inside Home, Admin, a workspace, a vertical product or a standalone route—or omit it entirely.

## Ownership boundaries

- alhambra_ui owns reusable presentation primitives such as DashboardMetric, DashboardMetricCard, DashboardMetricGrid and DashboardSection.
- HomeShell and AdminShell own shell layout, navigation regions and plugin contribution points.
- A dashboard feature owns metric mapping, filters, feature-specific presentation and user interaction.
- The host analytics/data capability owns queries, business metric definitions, tenant/principal authorization and freshness.
- Tenun chart adapters own chart catalog/rendering integration; do not add a duplicate chart registry or analytics service.

## Current ky_dashboard status

The source package is a consolidation candidate, not production-ready:

- Dashboard provider currently synthesizes demonstration sales, transaction, product and customer data locally.
- The package library barrel is empty while its test still targets a removed Calculator scaffold.
- The generated package manifest does not describe the complete source dependency surface.
- Responsive screen variants and older chart/table implementations coexist; consumers and behavior must be traced before removal.

See [ky_dashboard module guide](../../../modules/dashboard/ky_dashboard/README.md).

## Related architecture and migration records

- [Reusable dashboard presentation primitives M9](../../REUSABLE_DASHBOARD_PRESENTATION_M9.md)
- [Tenun dashboard composition M3](../../TENUN_DASHBOARD_COMPOSITION_M3.md)
- [Legacy dashboard chart migration M4](../../LEGACY_DASHBOARD_CHART_MIGRATION_M4.md)
- [Project dashboard Tenun migration M5](../../PROJECT_DASHBOARD_TENUN_M5.md)
- [Project analytics Tenun migration M6](../../PROJECT_ANALYTICS_TENUN_M6.md)
- [Project analytics read model M7](../../PROJECT_ANALYTICS_READ_MODEL_M7.md)
- [Project analytics provider UI M8](../../PROJECT_ANALYTICS_PROVIDER_UI_M8.md)
- [UI and shell capability](../ui/README.md)

## Migration gate

Before production use, replace demo providers with host-injected authorized read models, recover a deliberate public API and accurate manifest, migrate chart consumers through Tenun adapters, and test responsive/loading/empty/error behavior. Do not describe demo data as live analytics.
