# KY Gantt host activity-reader integration audit M29

## Executive finding

The repository currently defines the Gantt activity-reader contracts and a test-only conformance fixture, but does not contain a concrete production activity-reader adapter.

This is an integration gap, not proof that external consuming applications lack an implementation. The repository search was performed against the current `main` tree and checked for the public interface names and pagination method. No in-repository production implementation of `GanttScheduleActivityReader` or `GanttScheduleActivityPageReader` was found.

## Inventory

| Location | Role | Activity reader status |
| --- | --- | --- |
| `modules/project/ky_gantt/lib/src/host/gantt_host_contracts.dart` | Defines the single-page and optional paginated read ports, providers, response validation and typed errors. | Contract only; no persistence/query implementation. |
| `modules/project/ky_gantt/test/gantt_schedule_activity_pagination_test.dart` | Exercises pagination, validation, cursor errors and the panel using test doubles. | Test-only fake; not a host adapter. |
| `modules/project/ky_gantt/test/support/gantt_schedule_activity_reader_conformance.dart` | Reusable two-page contract assertion for host test suites. | Test-only conformance helper; no authorization or storage proof. |
| `examples/plugin_host_starter/lib/gantt_plugin.dart` | Composes the compiled plugin and injects host providers into contributed views. | Now accepts an optional host activity reader; no production reader supplied. |
| `examples/plugin_host_starter/test/gantt_plugin_test.dart` | Tests plugin lifecycle and host-provider injection. | Adds a fake paginated reader to verify dependency injection only. |
| `modules/project/ky_gantt/test/gantt_host_conformance_test.dart` | Reference in-memory host fixture for schedule commands, tenant-partitioned idempotency and journal behavior. | Does not implement activity reads and does not prove production DB isolation. |

The starter's existing `_ExampleScheduleReader` implements `GanttScheduleReader` for task snapshots. It is not an activity reader and must not be treated as one.

## M29 changes

- `GanttPlugin` accepts an optional `GanttScheduleActivityReader`.
- The contributed chart/dashboard ProviderScope overrides `ganttScheduleActivityReaderProvider` with that exact host instance (or null when omitted).
- The provider's existing runtime type check exposes pagination only when the injected reader also implements `GanttScheduleActivityPageReader`.
- A plugin-host test verifies that the exact paginated reader is available inside the contributed view through both public providers.
- The starter continues to make no assumptions about database, cursor signing, snapshot storage, tenant identity, authorization, or audit retention.

## Required production host implementation

A real host adapter must:

1. Resolve tenant, workspace and principal from trusted authenticated server/session context, never from cursor payload or caller-controlled UI fields.
2. Authorize the project and each disclosed event on every page request.
3. Bind a cursor to tenant, workspace, principal, project, filters, sort version and snapshot/consistency mode; reject tampering and cross-scope replay.
4. Apply the M28 total order `occurredAt DESC, eventId DESC` with matching stable ordinal/bytewise ID comparison in both query and cursor encoding.
5. Use keyset pagination for best-effort feeds; never offset pagination over a mutable event stream.
6. For snapshot-consistent feeds, retain an immutable logical snapshot for the cursor lifetime and return `GanttScheduleActivityCursorExpiredException` after expiry.
7. Return at most the requested limit, stable nonblank event IDs, safe host-authored summaries and only authorized task/actor metadata.
8. Return `GanttScheduleActivityAccessDeniedException` when current authorization no longer permits access. A valid cursor is not an authorization grant.
9. Test concurrent insertion/deletion, equal timestamp boundaries, cursor tampering/replay, tenant/workspace/principal/project switching, permission revocation, snapshot retention and expiry against the actual storage and authorization implementation.

## Acceptance evidence

Do not call the activity integration production-ready until a named host adapter and its real integration tests are linked here. The example's fake reader and Gantt's portable conformance fixture are necessary contract checks but are not evidence of production tenant isolation, authorization, durability or transaction isolation.

## Validation status

Source audit and plugin-host provider-wiring changes are represented in this milestone. Flutter formatting, analyzer, tests and host integration tests have not been run in this environment; no CI pass is claimed.
