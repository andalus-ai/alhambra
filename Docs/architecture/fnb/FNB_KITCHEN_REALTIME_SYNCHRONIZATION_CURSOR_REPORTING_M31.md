# F&B Kitchen real-time synchronization cursor reporting M31

## Problem

The durable sync session correctly advanced its checkpoint while replaying events, but its successful and page-limit results could report the cursor captured before replay. After cursor expiry, the reported cursor could likewise lag behind the snapshot/recovery progress. Consumers inspecting the result could therefore make decisions from stale synchronization progress even though the checkpoint store had advanced.

## Changes

- Report the latest recovered cursor in live, page-limit and recovery-round-limit results.
- Preserve checkpoint conflict and cursor-expiry recovery behavior; the checkpoint store remains authoritative.
- Add regressions asserting the returned cursor after initial snapshot plus replay and after expired-cursor snapshot recovery.
- Keep live transport notifications as wake-ups only. Durable replay remains ordered by the scope journal, with atomic snapshot/cursor recovery for expired checkpoints or notification-buffer overflow.

## Ownership and safety

- Kitchen owns synchronization orchestration and local result reporting.
- The host owns authenticated transport, trusted-scope authorization, durable journal, checkpoint compare-and-set and atomic snapshot implementation.
- Events remain at-least-once; application callbacks must be idempotent.
- No event payload is treated as a command, no stale action is replayed, and no second sync engine or UI primitive is introduced.

## Validation

- Regression tests added to `kitchen_ticket_sync_session_test.dart`.
- Flutter/Dart SDK is unavailable in this environment; formatter, analyzer and tests were not run locally.
- GitHub Actions remains the CI validation gate.
