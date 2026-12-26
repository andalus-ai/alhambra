# Android native SQLite background and foreground M33

## Goal

M33 adds an OS-driven Android emulator background/foreground transition while
a file-backed native sqflite connection remains open. It builds on M32's
Flutter lifecycle notification test without treating test-dispatched states
as proof of an actual task transition.

## Scenario

The generated Android host receives a test-only method channel implemented in
its temporary `MainActivity`. The handler moves the current task to the
background, then starts the same activity again after a short delay so Android
brings the task to the foreground.

The integration test:

- Opens a native file-backed `SqfliteDatabase` and commits a row.
- Requests the Android activity transition through the test-only method
  channel.
- Waits for the real Flutter lifecycle observer to report paused and then
  resumed.
- Verifies the original connection remains open and the committed row is
  readable.
- Commits and reads another row after foregrounding.

The scenario runs on the Android emulator lane. The test is explicitly skipped
on iOS; M32 continues to cover Flutter lifecycle notifications on the iOS
simulator.

## Evidence boundary

This verifies an Android emulator task background/foreground transition in
the generated integration host. It does not establish iOS OS-driven
backgrounding behavior, physical-device behavior, process-death recovery,
power-loss durability, memory-pressure termination, multi-process writer
coordination or filesystem-fault recovery. It does not prove behavior when
Android kills the process while backgrounded.

The method channel and activity code exist only in the generated CI host;
there is no production adapter API or platform-specific lifecycle policy.
Database lifecycle ownership remains with the application host.
