# Project Analytics Read Model Contract — M7

## Scope

M7 introduces typed presentation contracts for the Project Dashboard's visitor analytics summary. It does not add analytics storage, query implementation, authorization, or another plugin lifecycle.

## Ownership

- The host analytics capability implements `ProjectAnalyticsProvider` and owns data retrieval, metric definitions, timezone/calendar interpretation, principal authorization, tenant/workspace scoping, and freshness policy.
- The Project Dashboard module owns immutable view-facing DTOs and validation.
- The existing `TenunChartCatalog` remains the separate chart-definition port. The typed overview contract does not replace Tenun or duplicate chart configuration.

## Contract

- `ProjectAnalyticsQuery` uses a UTC half-open interval (`startUtc`, `endExclusiveUtc`) and an IANA timezone for calendar grouping. The host converts local calendar boundaries to UTC before querying.
- `ProjectAnalyticsMetric` carries a numeric value, explicit format, optional comparison value/label, and optional host-defined positive direction. The UI must not assume that an increase is good (e.g. bounce rate).
- `ProjectAnalyticsPageRow` carries page views, unique visitors and optional bounce ratio/duration.
- `ProjectAnalyticsDeviceShare` carries a normalized ratio from 0 to 1. The host owns normalization and may return a partial breakdown.
- `ProjectAnalyticsOverview` is a snapshot with UTC generation time and bounded/unique collections.

## Security and correctness

Provider implementations must authorize every request and filter by the active principal, tenant and workspace. Passing a provider into a widget or hiding a section is not authorization. The UI must not accept caller-supplied tenant IDs as a substitute for trusted host context.

The contract deliberately contains no database entities, SQL, HTTP client, cache, or global singleton. It is a presentation boundary, not an analytics backend. A later milestone can bind the summary widgets and date-range controls to this port once the host supplies a real implementation.

## M6 validation follow-up

The M6 focused workflow exposed formatting drift in `test/chart_section_test.dart` and `test/analytic_screen_test.dart`. M7 formats those test files and retains the focused formatter/analyzer/test workflow. The M6 workflow stopped at formatting, so its analysis and tests did not run; no retroactive pass is claimed.
