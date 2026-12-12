# ky_project_core

Framework-neutral domain primitives shared by Alhambra Project feature plugins.

## Scope

This package is the narrow shared contract layer for project identity and
references. It intentionally does not provide Flutter UI, persistence,
network clients, authentication, authorization, workspace membership, finance
ledger behavior, task execution, scheduling or plugin lifecycle.

## Current primitives

- `ProjectId`: opaque, non-empty identifier; no UUID assumption or ID generation.
- `ProjectReference`: stable project reference with an optional display hint.
- `ProjectStatus`: generic lifecycle state, separate from delivery health.
- `ProjectDateRange`: validated date range with endpoint-inclusive containment.
- `ProjectMemberReference`: reference to a host identity principal plus optional
  project-local role and allocation percentage.

Identity profile fields remain owned by Alhambra Identity. Workspace and tenant
scope are supplied by the host and are not inferred from a project identifier.
Project membership is not an authorization grant.

## Usage

```dart
import 'package:ky_project_core/ky_project_core.dart';

final projectId = ProjectId('project-123');
final project = ProjectReference(
  id: projectId,
  displayName: 'Regional warehouse rollout',
);
final dates = ProjectDateRange(
  start: DateTime.utc(2026, 1, 1),
  end: DateTime.utc(2026, 6, 30),
);
final member = ProjectMemberReference(
  principalId: 'identity-principal-42',
  role: 'Project Lead',
  allocationPercent: 50,
);
```

## Migration policy

Existing `ky_project`, `ky_project_management`, Gantt, Scrumboard and
Construction models are not aliases for these primitives. Migrate only after
their persistence formats, consumers and behavior are characterized. Use
adapters at package boundaries; do not change stored identifiers or serialized
enum values as part of this foundational addition.
