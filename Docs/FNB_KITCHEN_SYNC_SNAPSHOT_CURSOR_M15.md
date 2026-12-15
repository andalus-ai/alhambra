# Kitchen atomic snapshot and cursor — M15

Adds immutable `KitchenTicketSyncSnapshot` and
`KitchenTicketSyncSnapshotPort`. SQLite reads ticket rows, state versions
and scope-wide journal high-water mark inside one `BEGIN IMMEDIATE`
transaction. Snapshot reads do not advance the cursor.

`KitchenBoardSyncCoordinator` accepts an optional snapshot adapter. It
subscribes first, buffers notifications, applies the atomic snapshot and
ignores buffered durable events at or before the snapshot cursor. Later events
are reconciled normally. Version-gap refresh uses the same boundary. Legacy
query-only integrations remain compatible without claiming atomicity.

The cursor is scope-wide, even for station-filtered ticket views. Host owns
authentication, authorization, checkpoint persistence, transport and
reconnect scheduling. M14 remains the bounded replay runner. The snapshot
adapter must be the authoritative store that owns the ticket journal.

Tests cover cursor alignment across dispatch and ticket transition, plus
filtering of already-included buffered events and application of later events.
No local Dart/Flutter execution is claimed; CI must validate format, analysis
and tests.
