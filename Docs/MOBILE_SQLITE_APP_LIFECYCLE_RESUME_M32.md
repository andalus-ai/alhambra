# Native SQLite app lifecycle resume M32

## Goal

M32 verifies that the existing native sqflite adapter remains usable after
Flutter's app lifecycle binding dispatches an inactive → paused → resumed
sequence. It complements M31's repeated connection lifecycle stress and M21's
separate-process restart test.

## Scenario

The Android emulator and iOS simulator runner executes a dedicated integration
test that:

- Opens a file-backed native `SqfliteDatabase` and creates a table.
- Commits a row before lifecycle notifications.
- Dispatches `inactive`, `paused` and `resumed` through the Flutter test
  binding and records the observer callbacks.
- Verifies the adapter remains open and the pre-pause row is readable after
  resume.
- Commits and reads a second row after resume.

The test is run on both native platform lanes through the existing generated
host runner.

## Evidence boundary

This is a Flutter framework lifecycle-notification test using the actual
native sqflite plugin. The lifecycle states are dispatched by the test binding;
the test does not send the app to the OS background, prove suspension by the
operating system, exercise iOS/Android process scheduling, or simulate memory
pressure. It does not establish process-death, power-loss, physical-device,
multi-process or filesystem-fault guarantees. M21 remains the separate
externally terminated process-restart scenario.

No production adapter behavior or lifecycle policy is changed. Hosts remain
responsible for deciding whether to close/reopen databases around platform
lifecycle events; this test only guards the adapter's behavior when the
connection is retained.
