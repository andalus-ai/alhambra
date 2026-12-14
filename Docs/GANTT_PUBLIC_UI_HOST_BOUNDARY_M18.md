# Gantt public UI host boundary M18

## Problem

The M17 plugin-host adapter registered Gantt correctly through the existing
Alhambra runtime, but imported chart/dashboard widgets from internal paths
under `package:ky_gantt/gantt/screens/`. This bypassed the public presentation
barrel and coupled the host example to the package's source layout.

## Change

The host adapter now imports:

- `package:ky_gantt/ky_gantt.dart` for schedule contracts and providers.
- `package:ky_gantt/ky_gantt_ui.dart` for `GanttChartScreen` and
  `GanttDashboardScreen`.

The host starter and Gantt package guidance now make this import boundary
explicit. Internal implementation paths remain usable inside the package but
are not part of the supported application integration surface.

## Compatibility rule

- Add or change host-facing model, contract, or provider APIs through
  `ky_gantt.dart`.
- Add or change host-facing presentation widgets through
  `ky_gantt_ui.dart`.
- Do not ask consuming applications to import `src/`, `gantt/screens/`, or
  other internal package paths.
- Keep Gantt optional: hosts that do not need project scheduling must not
  depend on or register `ky_gantt`.

## Validation

The import change is compile-checked by the existing
`examples/plugin_host_starter/test/gantt_plugin_test.dart` when Flutter tests
run. The Flutter/Dart runtime is not available in this GitHub editing session;
formatting, analysis, and tests have not been executed here.
