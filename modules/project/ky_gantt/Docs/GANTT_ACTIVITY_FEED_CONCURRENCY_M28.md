# KY Gantt activity-feed concurrency and ordering M28

## Canonical ordering

All paginated activity pages use one total ordering:
1. `occurredAt DESC` (newest absolute instant first);
2. `eventId DESC` using stable ordinal/bytewise comparison of the immutable event ID when timestamps are equal.

The event ID tie-breaker is mandatory. It makes the ordering tuple unique and gives a keyset cursor a deterministic continuation point. Hosts must use the same comparison semantics in storage queries and cursor encoding; locale-aware collation is unsuitable. If a host cannot use this tie-breaker, it must introduce a separately versioned ordering contract rather than silently returning a different order.

The test-only `expectGanttScheduleActivityReaderConformance` fixture validates this total order within each page and across the page boundary. It does not sort or repair host results.

## Concurrent-write semantics

### Best-effort feeds

A best-effort cursor represents the last returned ordering tuple, not an offset. The next page applies a strict continuation predicate after that tuple using the exact ordering above.

- New events inserted ahead of the cursor after page one are not expected in the already-running traversal; they appear after a first-page refresh.
- New events inserted behind the cursor may appear later if their tuple falls after the cursor.
- Deleted events are absent from later reads. Deletion must not shift an offset and repeat an already-seen event.
- Updates that change an event's ordering timestamp or ID are prohibited. Corrections should be represented by a new event.
- The UI rejects duplicate IDs and ordering regressions. It cannot prove that a host has not omitted an event during concurrent mutation.

### Snapshot-consistent feeds

Every page reads from the same immutable logical snapshot identified by the opaque `snapshotId`. Inserts and deletes committed after snapshot creation must not alter that page sequence. The host retains the snapshot for the cursor lifetime, then returns `GanttScheduleActivityCursorExpiredException` after expiry.

Snapshot IDs and cursors are not authorization credentials. Re-authorize every request even when the snapshot and cursor are valid.

## Host adapter integration test matrix

Run these scenarios against the real repository/query adapter, not only an in-memory fake:

| Scenario | Required assertion |
| --- | --- |
| Equal timestamps | IDs are returned in descending stable/ordinal order within and across pages. |
| Insert at feed head | Best-effort traversal does not repeat existing rows; refresh sees the new head event. |
| Insert after current cursor | Behavior follows the documented keyset predicate and does not shift an offset. |
| Delete an unseen row | Deleted row is absent; remaining rows retain total order and no earlier row repeats. |
| Snapshot insert/delete | Existing snapshot traversal remains unchanged despite live-feed mutations. |
| Snapshot expiry | Expired snapshot returns the typed cursor-expired outcome and does not disclose another snapshot. |
| Cursor tampering/replay | Altered cursor and replay under another tenant, workspace, principal, project, filter, or sort are rejected. |
| Authorization revocation | Every page rechecks current authorization; no protected data is returned after revocation. |

For every host test, assert the exact sequence of event IDs, not only page lengths or timestamps. Include page-size boundaries and multiple events sharing one timestamp.

## Scope and limitations

This milestone strengthens the portable Gantt conformance fixture and documents required host integration behavior. It does not add a production activity database adapter, cursor signer, snapshot store, authorization implementation, or cross-tenant security mechanism. Those are host responsibilities and must be proven by host-owned integration tests.

## Validation

Added regression tests for valid equal-timestamp ordering, invalid order within a page, and invalid order across a page boundary. Run `dart format`, `flutter analyze`, and `flutter test` in the Flutter 3.50.1 workspace before merge. This GitHub source update is not evidence that those commands or CI have passed.
