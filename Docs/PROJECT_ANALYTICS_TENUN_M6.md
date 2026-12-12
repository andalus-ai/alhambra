# Project Analytics Tenun Migration — M6

Status: **Visitor Analytics presentation migrated to the shared host-provided Tenun chart catalog.**

## Verified legacy behavior

`lib/dashboard/analytic_screen.dart` previously contained:

- a direct `fl_chart` line chart and device pie chart;
- hard-coded session, duration, bounce-rate and conversion-rate metrics;
- deterministic generated-looking visitor series;
- hard-coded Top Pages rows and device percentages;
- a nonfunctional date-range dropdown.

These values were presentation fixtures, not a host analytics read model. Keeping them in a production-facing screen risked presenting invented data as real analytics.

## M6 implementation

The screen now:

- receives the same optional `TenunChartCatalog` as the Performance Overview;
- renders catalog-backed charts through `TenunDashboardView`;
- displays an explicit host-integration prompt when no catalog is supplied;
- removes all hard-coded visitor metrics, sample page rows, generated series and device percentages;
- removes its direct `fl_chart` import and the obsolete trend-indicator dependency.

`DashboardContentWidget` passes the catalog to both Dashboard and Analytics views. No new chart model, data repository, global service locator, plugin lifecycle or analytics persistence is introduced.

## Host responsibilities

The host analytics capability must provide chart definitions appropriate to the active principal, tenant and workspace. The UI does not establish authorization. Hosts that need KPI cards, top-page tables or date-range filtering must supply those through explicit analytics read models and query contracts in a later, separately reviewed integration; the presentation module must not invent values or infer authorization from visibility.

## Dependency cleanup

After M5 and M6 are merged, the Project Dashboard's direct Dart sources no longer import `fl_chart`. Before removing `fl_chart` from any workspace-level manifest or lockfile, search all modules and downstream consumers; this migration proves only the two audited Project Dashboard consumers are gone.

## Validation

Widget tests cover the missing-catalog prompt and empty catalog state, including assertions that the former demo values are absent. Run formatter, analyzer and tests in the complete workspace. Repository-wide architecture checks remain enabled and existing unrelated package-boundary violations must not be suppressed.
