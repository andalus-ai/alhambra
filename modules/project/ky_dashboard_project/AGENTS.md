# Project Dashboard Agent Instructions

These instructions supplement the repository root `AGENTS.md` and apply to
`ky_dashboard_project`.

- Keep this package optional and presentation-focused. Do not make it the owner
  of project analytics persistence, backend query execution, identity, tenancy,
  authorization or chart-definition storage.
- Use the existing `ProjectAnalyticsProvider` for typed visitor summaries and
  the existing `TenunChartCatalog` for chart definitions. Do not introduce a
  second analytics/chart lifecycle, global service locator or duplicate chart
  model.
- Never add fabricated KPI values, demo visitor series or hard-coded page/device
  statistics to production screens. Missing providers must produce an explicit
  integration state; loading, empty and failure states must remain distinguishable.
- Hosts must authorize every provider request using trusted principal and
  tenant/workspace context. UI visibility and caller-supplied scope are not
  authorization.
- For non-UTC reporting zones, use a host-supplied query factory backed by an
  IANA timezone database. Do not calculate timezone offsets or DST transitions
  in presentation widgets.
- Preserve Tenun as the chart renderer through the optional
  `alhambra_charts_tenun` adapter. Keep Tenun Pro and 3D integrations optional.
- Test provider loading, empty and failure states, date-window boundaries,
  metric formatting, and responsive rendering without live services.

- Reuse neutral presentation primitives from `alhambra_ui` (including dashboard metric cards/grids, sections, and shared loading/empty/error states) instead of maintaining local visual duplicates.
- Keep analytics-specific formatting and data mapping in the Project module; shared UI components accept already-presented values and never fetch or authorize analytics.
- Keep HomeShell and AdminShell independent. Dashboard content is a composable feature contribution, not an application shell.
