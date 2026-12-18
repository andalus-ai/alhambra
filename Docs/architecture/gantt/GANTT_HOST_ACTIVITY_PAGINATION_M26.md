# KY Gantt host activity pagination M26

## Contract

M26 adds cursor pagination without changing the legacy reader contract. Hosts that implement `GanttScheduleActivityPageReader` return a `GanttScheduleActivityPage` containing at most 20 events and an optional opaque `nextCursor`. Gantt passes that cursor back unchanged with the same project ID. A null cursor means the feed is complete.

Hosts that only implement `GanttScheduleActivityReader` remain compatible and expose one non-paginated page. Gantt never fabricates a cursor or pretends that such a reader can load older events.

## Ordering and consistency

Every page is independently validated using the M25 rules: non-blank unique event IDs, non-blank summaries, bounded size, and newest-first ordering. The panel additionally rejects duplicate event IDs across pages and rejects a page whose newest event is newer than the previous page's oldest event.

The host must use a stable ordering with a deterministic tie-breaker (for example, event time plus immutable event ID) and bind cursors to the authenticated principal, tenant/workspace, project, query/filter set, and sort definition. Cursors should be opaque, tamper-resistant, and short-lived where appropriate. The host must re-authorize every page request; a cursor is not an authorization token.

## UI behavior

The project activity panel keeps already loaded events visible while an older page is requested. Failed page loads preserve the current feed and offer retry. Refresh clears the accumulated pages and requests a new first page. A reader without pagination remains a valid single-page integration.

## Non-goals

Gantt does not own audit persistence, retention, authorization, cursor encoding, snapshot isolation, or real-time subscriptions. Hosts must decide whether cursor pagination is snapshot-consistent or best-effort and document the resulting behavior.

## Validation

Added contract/provider and widget coverage for cursor forwarding, legacy-reader compatibility, page boundary ordering/identity, append behavior, retry preservation, and refresh reset. Run `dart format`, `flutter analyze`, and `flutter test` in the resolved Flutter workspace before merge.
