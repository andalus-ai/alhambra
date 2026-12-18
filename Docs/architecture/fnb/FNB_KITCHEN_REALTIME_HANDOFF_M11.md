# F&B Kitchen Race-free Realtime Handoff (M11)

## Goal

Close the event-loss race in the optional realtime board coordinator while
keeping the durable ticket store authoritative and keeping transport concerns
outside `ky_kitchen`.

## Problem

The previous coordinator read a durable snapshot and only subscribed after the
read completed. A ticket could be committed and published after the snapshot
was read but before the subscription became active. That event would not be
present in the snapshot and would never reach the board until a later refresh.

A second race existed when a durable snapshot returned after a newer event had
already updated the board: blindly replacing the board could roll a ticket
back to an older state version.

## Changes

- Subscribe at trusted scope before starting the durable snapshot.
- Buffer events until the initial snapshot has been applied, then replay them
  through normal scope, event-ID and monotonic state-version validation.
- Bound the pre-snapshot buffer. If it overflows, discard the incomplete
  sequence and recover from a fresh durable query.
- Merge snapshot rows against locally observed rows and retain a locally
  observed ticket when its state version is newer than the snapshot response.
- Subscribe at scope and filter selected-station visibility locally, so
  correctness does not rely on a transport adapter implementing station
  filtering consistently.
- Surface stream completion as reconnecting. The host owns reconnect
  scheduling and calls `reconnect()`; no hidden timers or transport clients
  are introduced.
- Add a regression test that publishes a state transition while the initial
  snapshot is blocked and verifies that the event is replayed after the
  snapshot.

## Delivery and security boundaries

The durable SQLite store remains the source of truth. Realtime events are
notifications carrying complete committed ticket snapshots, not commands.
Scope authorization remains the host's responsibility; a scope field in an
event is never proof of authorization. Durable cursor management, transport,
reconnect/backoff, authentication and adapter lifecycle remain host-owned.

The bounded event-ID cache is an optimization only. Correctness continues to
come from monotonic per-ticket state versions and durable snapshot recovery.

## Validation

Added a deterministic regression test for the snapshot/subscription race.
Run `dart format`, `flutter analyze` and `flutter test` in
`modules/fnb/ky_kitchen`. GitHub Actions is the validation source for this
remote-only implementation; no local Dart/Flutter execution is claimed.
