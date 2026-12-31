# F&B Kitchen synchronization lifecycle hardening M32

## Decisions

- The synchronization checkpoint is scoped to the trusted Kitchen scope. A station-filtered snapshot cannot safely replace that checkpoint because it may omit events/tickets for other stations.
- The session therefore subscribes and snapshots scope-wide. Station selection is a board projection concern and must not narrow the durable synchronization stream or snapshot.
- Reconnect drains the current session via `stop()` before opening a replacement subscription. The previous recovery operation is awaited so snapshot application and checkpoint replacement cannot race a new lifecycle generation.
- Disposal fences new starts and transport callbacks before waiting for teardown.

## Changes

- Keep the existing `stationId` named parameters for source compatibility, but explicitly document that they do not filter durable scope synchronization.
- Make reconnect use the deterministic stop/start lifecycle.
- Mark the session disposed before awaiting stop so concurrent callbacks and new public operations are fenced.
- Add regression tests for station-scope neutrality, replacement subscription count, reconnect completion and disposal behavior.

## Ownership

The Kitchen sync session coordinates one trusted scope. The host owns transport authentication, scope authorization, durable journal, checkpoint persistence and atomic snapshots. The board/controller owns station filtering and presentation. No second sync engine or station-specific checkpoint is introduced.

## Validation

Regression tests added. Flutter/Dart SDK is unavailable in this environment; formatter, analyzer and tests were not run locally. GitHub Actions remains the validation gate.
