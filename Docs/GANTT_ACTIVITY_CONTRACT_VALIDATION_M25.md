# KY Gantt host activity contract validation M25

## Contract enforced by Gantt

The host activity reader remains the authority for tenant/workspace/principal/project authorization and for deciding which events and metadata may be disclosed. M25 adds defensive validation at the provider boundary so every consumer receives a consistent result:

- At most 20 events, matching the requested reader limit.
- Event IDs must be non-blank and unique within the response.
- Host-authored summaries must be non-blank.
- Events must be newest-first by `occurredAt`. Equal timestamps are allowed and retain host order.
- The returned list is immutable.

Invalid responses raise `GanttScheduleActivityContractException`. Gantt does not silently sort, truncate, deduplicate, or synthesize missing values, because doing so would conceal host adapter defects and could alter audit ordering.

## Timestamp policy

`occurredAt` represents an absolute event instant. UTC is recommended for host interoperability; comparison uses Dart's `DateTime` instant semantics and does not reject local DateTime instances solely because `isUtc` is false.

## Deliberate non-goals

This validation does not replace host authorization, event retention, pagination/cursors, database consistency, or audit immutability. It validates the returned page only; the host remains responsible for querying the correct authorized scope and producing a complete, newest-first page.

## Tests

Provider tests cover valid newest-first results, duplicate/blank identifiers, blank summaries, incorrect ordering, over-limit responses, and immutable snapshots. Run `dart format`, `flutter analyze`, and `flutter test` in the resolved Flutter workspace before merge.
