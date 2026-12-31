# Android SQLite repeated process-kill recovery M37

## Goal

M37 repeats the M35 interrupted-transaction process-kill scenario across
three Android emulator app-process cycles, checking recovered committed state
and SQLite structural integrity after each relaunch.

## Scenario

For each cycle from 1 through 3, the generated host runner:

1. Starts a fresh integration-test invocation against the same installed app.
2. Executes a mutation inside a native sqflite transaction and waits at the
   test-only readiness checkpoint before commit.
3. Sends HOME and force-stops the Android app process.
4. Starts a separate verification invocation without uninstalling the app or
   clearing app data.
5. Runs `PRAGMA integrity_check`, verifies that the interrupted mutation is
   absent and all earlier committed recovery markers remain, then commits the
   current cycle's recovery marker.
6. Runs `PRAGMA integrity_check` again and verifies the complete expected
   committed-row sequence.

The first write phase creates the database and baseline row. The final
verification phase removes the test database.

## Evidence boundary

This is repeated deterministic Android emulator force-stop coverage at one
checkpoint inside an uncommitted transaction. It does not test arbitrary
instruction-level kill timing, process memory pressure, physical devices,
power loss, storage-controller guarantees, iOS process termination,
cross-process writers, WAL-specific behavior, filesystem corruption repair,
or backup/restore.

No production adapter behavior, journal-mode policy, retry policy or runtime
fault-injection switch is introduced. Native execution and CI results remain
the source of evidence; do not claim the scenario passed until its workflow
has completed successfully.
