# ky_project

The Alhambra Project feature package. This package is the integration-facing
facade for project features; canonical, framework-neutral project value types
are owned by [ky_project_core](../ky_project_core/README.md).

## Stable public API

Import `package:ky_project/ky_project.dart` for the canonical project core
types, including `ProjectId`, `ProjectReference`, `ProjectStatus`,
`ProjectDateRange`, and `ProjectMemberReference`.

## Migration boundary

The older files under `lib/project/` are retained for compatibility while
their application state, demo data, widgets and dependencies are extracted.
They are not re-exported from the package barrel. In particular, the legacy
`Project` and `Task` declarations are not canonical domain contracts.
Do not persist or exchange those presentation models as cross-plugin APIs.

New integrations should use the stable core types and host-injected ports.
Do not introduce global providers, app routes, or a Project-specific plugin
manager into the shared plugin runtime.

## Development

Run package checks from this directory with `flutter test` and
`flutter analyze`. The package is currently repository-local and is not
published to pub.dev.
