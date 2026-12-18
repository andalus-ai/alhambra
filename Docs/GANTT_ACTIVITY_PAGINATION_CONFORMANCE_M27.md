# KY Gantt activity pagination consistency and host conformance M27

## Consistency modes

Each `GanttScheduleActivityPage` declares one mode for the complete cursor chain:

- **Snapshot-consistent:** every page represents one immutable logical feed snapshot. Each page must carry the same non-empty opaque `snapshotId`. The host cursor is bound to that snapshot and its retention policy.
- **Best-effort:** pages are evaluated against a changing feed. The page must not advertise a snapshot ID. Concurrent writes can affect later pages; the host should use keyset pagination and document possible omissions or changes.

The mode cannot change within a cursor chain. Gantt validates metadata on every page and compares later pages with the first page. Snapshot IDs are opaque and are not authorization credentials.

## Stable ordering

Hosts should order by event timestamp descending and immutable event ID descending (or another documented deterministic tie-breaker). The tie-breaker is important when multiple events share the same timestamp. Gantt validates newest-first timestamps and page boundaries; it does not reinterpret or sort host records.

For best-effort feeds, keyset cursors should encode the complete last-seen ordering tuple, not an offset. This avoids the common offset-pagination shift when new events are inserted at the head. Deletions may still cause omissions unless the host offers snapshot consistency.

## Cursor lifecycle and authorization

- Re-authorize every request using the current authenticated principal, tenant, workspace, and project.
- Bind cursors to scope, filters, sort order, and (for snapshot-consistent mode) the retained snapshot.
- Throw `GanttScheduleActivityCursorExpiredException` when a cursor or its snapshot is no longer valid. The panel preserves visible events and offers a refresh from page one rather than retrying the same cursor.
- Throw `GanttScheduleActivityAccessDeniedException` when current authorization no longer permits the feed. The panel preserves already visible events, stops retrying the cursor, and offers a refresh after the host session/authorization state has been updated.
- Treat cursor tampering, scope mismatch, and unauthorized access as host-side security failures. Never return data merely because a cursor was previously issued.

## Reusable host conformance fixture

`test/support/gantt_schedule_activity_reader_conformance.dart` provides `expectGanttScheduleActivityReaderConformance`. It exercises the first two pages and checks:

- bounded page size, non-empty summaries and event IDs, and uniqueness within/across pages;
- newest-first ordering within pages and at the page boundary;
- cursor advancement and non-empty pages that advertise another cursor;
- stable consistency mode and snapshot ID for snapshot-consistent feeds;
- absence of snapshot IDs for best-effort feeds.

The fixture is intentionally a test-only helper and is not exported by the package. It checks only the contract visible through the Gantt port.

## Required host-specific integration tests

Each host must add tests against its real storage and authorization adapter for:

1. concurrent insertions at the head while traversing a best-effort cursor chain;
2. deletion of records between pages and the documented omission semantics;
3. deterministic tie-breaking for equal event timestamps;
4. snapshot retention and expiry for snapshot-consistent feeds;
5. cursor tampering, replay under a different project, and filter/sort mismatch;
6. principal role revocation, tenant/workspace switching, and re-authorization on every page;
7. no data disclosure after access denial, even when a previously valid cursor is replayed.

The reusable fixture does not prove tenant isolation, access control, database isolation, retention, or audit completeness.

## UI behavior

The activity panel retains the already loaded feed after cursor expiry or authorization changes. It does not retry the same invalid cursor; it offers a refresh action that starts a new first-page request. Ordinary transient failures retain the existing retry behavior.

## Validation

Added model/provider validation, cross-page snapshot checks, typed cursor/authorization failure handling, and test coverage for consistency metadata, mismatched snapshots, expiry, access denial, and the reusable conformance fixture. Run `dart format`, `flutter analyze`, and `flutter test` in the Flutter 3.50.1 workspace before merge. No runtime or CI pass is implied by this documentation.
