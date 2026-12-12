# KY Gantt Plugin Boundary and Consolidation — M0

## Decision

Treat `modules/project/ky_gantt` as the candidate Gantt feature package, not
as an already-complete Alhambra plugin. Preserve its current implementation
while establishing explicit ownership and extraction gates. This milestone is
an inventory and contract baseline; it deliberately avoids a speculative
large-scale move of 165 Dart source files.

## Verified repository observations

- The package contains 173 tracked files, including 165 Dart files.
- `README.md` is still the generated TODO template.
- `pubspec.yaml` still has the generated description and declares only Flutter,
  despite implementation imports of Riverpod, go_router, and `kaysir`.
- `lib/ky_gantt.dart` is still a generated Calculator placeholder.
- `lib/gantt/gantt_main.dart` is a compatibility export of
  `gantt_dashboard.dart`; the latter exports `GanttTask` and
  `GanttTaskKind` from the package's own public barrel.
- The only current package test is the generated Calculator test.
- `gantt/screens/gantt_screen.dart` directly reads the project portfolio
  provider and uses application routes.
- `gantt/screens/gantt_dashboard_screen.dart` directly imports the
  `kaysir/widgets/ui` package and project portfolio provider.
- `ky_project_management` imports Gantt schedule health and dependency
  services. This creates a cross-module dependency from project management
  into Gantt that must be reviewed for ownership inversion.
- Project management also has its own milestone timeline service. It is a
  distinct milestone presentation, not automatically a duplicate of task-level
  Gantt scheduling.

## Ownership matrix

| Concern | Canonical owner | Gantt responsibility |
|---|---|---|
| Project aggregate and portfolio | Project management / host | Consume project labels and IDs |
| Task persistence and tenant scope | Host/project management | Consume schedule snapshots |
| Authorization | Host/backend | Render permitted actions only |
| Task schedule visualization | Gantt | Own |
| Timeline viewport, zoom, filters | Gantt | Own |
| Dependency graph semantics | Shared scheduling domain, to be decided | Visualize canonical insights |
| Schedule health and baseline math | Shared scheduling domain, to be decided | Present canonical results |
| Durable schedule edits and conflict handling | Host/project management | Emit edit intents and display outcomes |
| Navigation and route registration | Host | Expose navigation callbacks/contributions |
| Generic widgets and design tokens | Alhambra UI | Consume optional neutral UI primitives |

## Duplication and coupling audit

1. **Public API mismatch:** the public library is a placeholder while internal
   Gantt barrels expect task types from it. First restore and test the actual
   model/contracts before moving consumers.
2. **Manifest drift:** direct dependencies used by implementation are absent
   from the package manifest. Reconstruct the manifest from actual imports and
   split reusable and host-only dependencies.
3. **Host coupling:** screen classes directly access Riverpod project providers,
   application route paths, and product-specific widgets. Move those behind
   host adapters.
4. **Cross-module ownership:** project management calls Gantt dependency and
   schedule-health services. Move reusable scheduling rules to a neutral
   scheduling contract/domain package or establish explicit ownership in
   project management, then let Gantt depend on that owner. Do not duplicate
   the algorithms.
5. **Test gap:** replace the Calculator scaffold test with domain, widget,
   adapter, and plugin composition tests.

## Target composition

The host composes a compiled Gantt contribution and supplies narrow ports:

- `GanttScheduleReader`: scoped schedule snapshot/query.
- `GanttScheduleEditor`: validated edit command with revision/expected-version
  and idempotency metadata where applicable.
- `GanttProjectContextReader`: project labels and permitted project context.
- `GanttNavigation`: host navigation callbacks.
- `GanttPermissionView`: presentation-only action availability, backed by
  authoritative host checks on every command.

The names above are proposed contracts, not existing APIs. Do not introduce
them until M1 maps the existing data model and command semantics.

## Milestones

### M0 — Inventory and ownership baseline (this change)
- Document current package status and dependency/ownership gaps.
- Add package-specific contributor rules.
- Do not delete or move implementation files.

### M1 — Public API and dependency repair
- Identify the canonical task model and schedule command semantics.
- Replace Calculator placeholder with deliberate exports.
- Rebuild manifest from source imports and workspace constraints.
- Add deterministic tests for date and dependency invariants.

### M2 — Host decoupling
- Replace project providers, app routes, and product widgets with injected ports.
- Keep a host adapter in the owning application.
- Remove reverse dependencies from project management into Gantt presentation.

### M3 — Plugin contribution
- Add stable plugin/capability metadata and contribution registration using
  existing Alhambra plugin API/runtime contracts.
- Host supplies compiled bundle; no downloaded Dart code execution.
- Add activation, partial-failure, deactivation, and resource-disposal tests.

### M4 — Consolidation and release
- Consolidate duplicate schedule-health/dependency/date algorithms.
- Remove obsolete compatibility surfaces with documented migration.
- Add host example, package CI, changelog, and release metadata.

## Non-goals

- Do not move project portfolio/task persistence into Alhambra core.
- Do not create a second project/task model solely to make the plugin compile.
- Do not make Gantt mandatory for Alhambra UI consumers.
- Do not claim dynamic code loading, authorization, durable writes, or exactly-once
  schedule updates from plugin registration or UI behavior.
