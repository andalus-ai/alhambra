# Android SQLite background process termination M34

## Goal

M34 verifies recovery of already committed native SQLite data when Android
force-stops the application after it has entered the background, then the same
installed app is relaunched as a fresh process.

## Scenario

The Android emulator lane runs a dedicated two-phase integration test:

1. The write phase creates a file-backed table and commits a sentinel row.
2. The generated Android host emits a test-only logcat readiness marker.
3. The runner sends HOME, waits for the app to background, and issues
   `am force-stop` against the generated application ID.
4. The runner verifies the old process is gone.
5. A separate integration-test invocation launches the same installed app and
   reads the committed row from the same app-private database path.
6. The fresh process commits a second row and reads both rows.

The test is Android-only. Existing M21 continues to provide the separate
Android/iOS process-restart scenario without the background-first step.

## Evidence boundary

This verifies committed-row recovery after an externally requested Android
emulator force-stop while the app is backgrounded. It does not establish
physical-device reliability, OS memory-pressure kill behavior, arbitrary
process termination at every instruction boundary, rollback of an in-flight
transaction at kill time, sudden power-loss durability, iOS OS-driven process
termination, multi-process writer guarantees or filesystem corruption
recovery.

No production adapter lifecycle behavior is changed. The method channel and
process control are test-host/runner-only.
