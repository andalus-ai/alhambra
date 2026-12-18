# KY Gantt crash-safe operation journal and recovery M15

## Goal

M15 closes the process/route-loss gap in the schedule write lifecycle. The screen-local operation session is still useful for single-flight UI behavior and exact retries, but it is not durable. Production schedule edits now require host-provided write-ahead journaling and idempotency reconciliation.

## Contracts

- `GanttScheduleOperationJournal` reads, atomically writes, and clears the single pending logical operation for an editing session.
- `GanttScheduleOperationJournalEntry` retains the exact command envelope and project scope, including the original idempotency key.
- `GanttScheduleOperationReconciler` asks the host's authoritative idempotency ledger whether the operation committed, did not commit, conflicts, remains in progress, or has an unknown outcome.
- `GanttScheduleOperationRecoveryCoordinator` persists before dispatch, clears only definitive outcomes, and restores/replays the exact operation after restart.
- The in-memory operation session now supports restoring an operation from the durable journal.

## Startup recovery behavior

| Host reconciliation | Gantt behavior |
|---|---|
| committed | Clear journal; do not dispatch again |
| notCommitted | Restore and replay the exact command and key |
| revisionConflict | Clear stale journal; refresh snapshot; require a new user intent |
| inProgress | Keep journal; block new edits; allow reconciliation again |
| unknown | Keep journal; block new edits; allow reconciliation again |

An ambiguous dispatch failure retains the journal entry. A journal write failure prevents dispatch. The screen does not enable schedule edits until startup recovery is safe.

## Host implementation requirements

1. Implement durable, atomic storage for the exact typed operation. A production adapter needs a versioned command codec so entries can be decoded after app/package upgrades.
2. Partition journal records by tenant, workspace, principal/session, and schedule identity as appropriate. Never let one principal recover another principal's pending operation.
3. Persist the journal before invoking the editor. Protect schedule data at rest and apply retention/cleanup policy only after definitive reconciliation.
4. Reconcile against the same durable idempotency ledger used by `GanttScheduleEditor.execute`. An eventually-consistent schedule query is not sufficient evidence of commit/non-commit.
5. Return `notCommitted` only when the host can prove that the key was not accepted and no command transaction can still commit. Otherwise return `inProgress` or `unknown`.
6. Make command execution idempotent under concurrent duplicate requests and return the original outcome for a committed key.

## Limits

- This milestone defines host ports and the client recovery protocol; it does not ship a production database journal adapter or a host idempotency ledger.
- Journal entries are modeled as typed operations. The host adapter owns durable serialization, schema versioning, encryption, and migrations.
- The current package supports one pending operation per Gantt editing session. Multi-device/multi-actor conflict resolution remains a host concern.
- Recovery must run before schedule writes are enabled. If the outcome is unknown or still processing, users cannot submit a replacement operation.
- The schedule reader remains the authoritative refreshed read model after a definitive outcome.

## Tests added

- Journal is written before dispatch and retained after an ambiguous failure.
- Retry reuses the exact operation and key, then clears the journal on success.
- Restart recovery replays only after a definitive `notCommitted` response.
- Already-committed operations are cleared without duplicate dispatch.
- Unknown outcomes remain journaled and are not replayed.

## Validation

The GitHub connector does not provide a Dart/Flutter runtime. `dart format`, `flutter analyze`, and `flutter test` have not been executed here. CI must run these checks before merge.
