# Kitchen sync session orchestration — M16

## Goal

Provide one reusable handoff between realtime notifications, durable replay,
checkpoint recovery and atomic snapshots. The session belongs to the Kitchen
domain package; it does not own a network client or a database implementation.

## Flow

1. Subscribe to the host transport before reading checkpoint state.
2. If no checkpoint exists, load and apply an authorized atomic snapshot,
   then replace the checkpoint with that snapshot's cursor.
3. Replay retained journal pages through M14's
   `KitchenTicketSyncRecoveryRunner`. Each event is applied before its
   checkpoint compare-and-set.
4. If the cursor expired, load and apply a fresh atomic snapshot before
   replacing the checkpoint; then resume replay.
5. Compare the journal high-water cursor after replay. Repeat until the
   checkpoint catches up. Live notifications are wake-up signals, not a
   second state authority.
6. Bound notification buffering and recovery rounds. Overflow triggers a
   fresh snapshot rather than applying a partial notification sequence.

## Ownership and guarantees

- Kitchen owns transport-neutral orchestration contracts and status results.
- Host supplies the live transport, trusted scope, authorization, durable
  checkpoint adapter, atomic snapshot adapter and idempotent apply callbacks.
- SQLite journal remains the replay source of truth; the snapshot adapter must
  read ticket rows and cursor from one consistent committed view.
- Delivery remains at-least-once. Apply callbacks must be idempotent.
- Checkpoint CAS conflicts are surfaced; multiple sessions must not silently
  overwrite one another.
- No transport, background scheduler, checkpoint database or authentication
  implementation is introduced here.

## Validation

Authored tests cover initial snapshot plus replay, expired cursor recovery and
notification-triggered catch-up. Run Flutter formatting, analysis and tests in
CI; no local Flutter execution is claimed.

- The M14 snapshot checkpoint replacement method is not itself compare-and-set.
  Host adapters must serialize snapshot replacement against active recovery
  workers for the same trusted scope (for example with a scope lease/lock).
