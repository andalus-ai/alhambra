# Legacy chart samples

This directory is retained for compatibility while chart consumers are
migrated. It is no longer the owner of chart rendering or chart-engine code.

New chart rendering must use the separately maintained Tenun project through
the optional Alhambra integration package
[`alhambra_charts_tenun`](../../../packages/alhambra_charts_tenun/README.md).

Rules:

- Do not add another chart registry, painter engine, sampling implementation,
  export engine, or chart configuration model here.
- Keep dashboard-specific layout/composition in the Dashboard capability;
  obtain chart data through host-owned analytics/reporting ports.
- Keep legacy sample widgets until imports, exports, routes and downstream
  consumers have been audited and migrated.
- Do not make `alhambra_ui` depend on Tenun. Hosts opt into the adapter
  package when they need chart functionality.
