# Android SQLite recovery integrity verification M36

## Goal

M36 strengthens the M35 interrupted-transaction recovery scenario with
SQLite's own structural integrity check in the fresh process that reopens the
database after Android force-stop.

## Scenario

The M35 Android emulator runner still performs the process termination at the
same deterministic checkpoint. In its verify phase, the test now:

1. Opens the same app-private file-backed database in the fresh process.
2. Runs `PRAGMA integrity_check` and requires the single result `ok`.
3. Verifies the baseline committed row survived and the interrupted
   transaction's uncommitted row is absent.
4. Commits a new row, runs the integrity check again, and verifies the final
   committed rows.

This adds no production adapter behavior, runtime fault-injection switch,
journal-mode override or lifecycle policy. It relies on SQLite's default
database configuration supplied by the host.

## Evidence boundary

The check verifies SQLite structural integrity at the tested post-recovery
observation points on the Android emulator. It does not establish power-loss
durability, physical-device reliability, arbitrary process-kill timing,
filesystem corruption repair, storage-controller guarantees, iOS process-kill
behavior or cross-process writer coordination. A passing integrity check is
not a substitute for backup/restore testing or independent corruption tests.

The scenario is layered on M35 and must be evaluated together with that
prerequisite branch/PR. Native execution and CI results remain the evidence
source; local formatting, analysis or emulator results must not be inferred.
