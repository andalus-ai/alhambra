# F&B Kitchen Durable Sync Cursors (M12)

## Goal

Define a stable, transport-independent contract for replaying committed Kitchen
ticket changes after reconnects, missed notifications and process restarts.

## Domain changes

- Added `KitchenTicketSyncCursor`, a value object bound to one trusted scope
  and a monotonically increasing position.
- Added `KitchenTicketSyncReplayPage`, an immutable bounded page that validates
  event scope, strict position ordering, cursor advancement and expiry rules.
- Added `KitchenTicketSyncReplayPort` with `replayAfter` and
  `currentCursor` operations.
- Added optional `cursorPosition` to `KitchenTicketSyncEvent`. Existing
  ephemeral event producers remain source-compatible, but events without a
  durable position cannot be used as resume checkpoints.
- Added focused tests for cursor equality, defensive immutability, ordering,
  cross-scope rejection, missing positions, expired cursors and non-progressing
  pages.

## Required adapter semantics

1. Cursor positions are monotonic within one trusted scope.
2. Replay returns all retained events after the supplied cursor, in strict
   ascending position order, up to the requested limit.
3. The returned cursor identifies the last event in a non-empty page.
4. If retention has removed the requested position, the adapter reports
   `cursorExpired`; it must not silently jump to the latest position.
5. Expiry responses contain no partial events. The host must take a fresh
   authorized snapshot and then resume from a newly issued cursor.
6. Scope authorization is performed by the host before calling the adapter.
   Scope IDs and cursors supplied by clients are not authorization evidence.

## Explicit non-goals

M12 adds the domain contract only. It does not claim a SQLite journal,
transactional event append, cursor retention/compaction, WebSocket/SSE adapter,
or UI replay orchestration. Those must be implemented and tested together in
the next adapter milestone. The existing SQLite outbox remains a dispatch
integration outbox, not a general-purpose ticket state event journal.

## Validation

A focused Flutter test file covers the pure contract invariants. CI must run
formatting, analysis and the full Kitchen domain suite. No local Dart/Flutter
execution is claimed for this remote implementation.
