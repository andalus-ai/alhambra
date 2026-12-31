# Android SQLite interrupted transaction process kill M35

## Goal

M35 verifies SQLite transaction atomicity when the Android app process is
force-stopped while a native transaction has executed a mutation but has not
committed.

## Scenario

The Android emulator lane uses two distinct app launches:

1. The write phase creates a file-backed table and commits a baseline row.
2. It starts a native sqflite transaction and inserts a second sentinel row.
3. While the transaction callback is still awaiting completion, the generated
   host emits the existing test-only logcat readiness marker.
4. The runner sends HOME and issues Android `am force-stop` against the app.
5. A fresh integration-test invocation opens the same app-private database.
6. It verifies the baseline committed row remains and the in-transaction row
   is absent, then commits and reads a new row to prove continued usability.

The test is Android-emulator-only. It deliberately does not attempt to make
the transaction callback complete or roll back gracefully before process
termination.

## Evidence boundary

This verifies recovery from an externally requested Android emulator
force-stop at one deterministic point after a mutation and before transaction
commit. It does not prove every possible instruction-level kill boundary,
OS memory-pressure behavior, physical-device reliability, sudden power-loss
durability, storage-controller guarantees, iOS process-kill behavior,
multi-process writer coordination or filesystem-corruption recovery.

No production adapter behavior is changed. Process control and readiness
signaling remain in the generated CI host and runner.
