# Reusable Dashboard Presentation Primitives — M9

## Scope

M9 adds neutral dashboard presentation primitives to `alhambra_ui` and migrates the Project Visitor Analytics overview to consume them.

## Public components

- `DashboardMetric` is an immutable presentation value containing a label, already-formatted value, optional icon/description and optional host-defined comparison metadata.
- `DashboardMetricCard` renders the metric using the active Material theme. A directional icon appears only when the host supplies an explicit semantic direction.
- `DashboardMetricGrid` uses its available layout constraints and configurable minimum card width, maximum columns and spacing. It does not assume the device's full screen width.
- `DashboardSection` standardizes a title, optional description/actions and content spacing.

The Project Analytics module maps its typed M7/M8 read model to these presentation values. It remains the owner of analytics-specific formatting and data presentation. The shared UI package owns only reusable visual structure.

## Existing shared states

The package already provides `LoadingState`, `EmptyState` and `ErrorState`. M9 intentionally reuses these existing primitives rather than creating dashboard-specific copies. Dashboard-specific loading-state orchestration remains the responsibility of the consuming feature.

## Boundaries

These components do not fetch data, interpret business metrics, authorize access, choose a dashboard shell, persist layout preferences or create plugin registrations. HomeShell and AdminShell remain independent shell experiences. Dashboard content can be composed inside either shell or used standalone.

## Validation

The `alhambra_ui` package workflow runs formatting, analysis and widget tests for the new dashboard components. The Project Dashboard focused workflow continues to validate the migrated analytics consumer and its provider contract. CI results are reported separately; adding the workflow does not imply a local test run.
