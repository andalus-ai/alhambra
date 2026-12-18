# Kitchen SQLite durable event journal — M13

## Goal

Implement the M12 replay contract in the optional SQLite adapter without moving
storage concerns into `ky_kitchen`.

## Implementation

- Schema version 3 adds a per-scope cursor table and an append-only ticket
  snapshot journal.
- Accepted dispatch writes append one event for each committed station ticket
  in the same transaction as the ticket rows, idempotency claim and dispatch
  outbox row.
- Successful operator transitions append the updated ticket snapshot in the
  same transaction as the ticket update and operator audit.
- Exact dispatch and command replays do not create additional events.
- Each scope has a monotonic integer sequence independent of other scopes.
- Replay is bounded (1–500), ordered by sequence, scope checked, and rejects
  cursors ahead of the high-water mark.
- Retention advances an explicit first-retained position. A cursor older than
  that floor returns an expired page without partial events.

## Operational contract

The journal is separate from the dispatch outbox. The outbox supports
at-least-once publication attempts; the journal supports durable client
recovery. Events contain full ticket snapshots so clients can reconcile
stateVersion without reconstructing a delta chain.

The host owns trusted scope, authorization, retention scheduling, advertised
retention windows, transport and fresh-snapshot orchestration. An expired
cursor requires a fresh authorized snapshot before replay resumes. SQLite
encryption, backups and filesystem controls remain host responsibilities.

## Validation

Tests added for dispatch and transition ordering, duplicate suppression,
scope isolation, retention expiry and file-backed restart recovery. CI must
run formatting, analysis and package tests; no local Dart/Flutter execution
is claimed.
