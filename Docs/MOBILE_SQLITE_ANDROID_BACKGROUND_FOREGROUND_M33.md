# Android native SQLite background and foreground M33

## Goal

M33 adds an OS-driven Android emulator background/foreground transition while
a file-backed native sqflite connection remains open. It builds on M32's
Flutter lifecycle notification test without treating test-dispatched states
as proof of an actual task transition.

## Scenario

The generated Android host exposes a test-only method channel that writes a
logcat readiness marker. The integration test opens the database, commits a
row and waits at that checkpoint. The runner then:

1. Sends Android's HOME key event to move the app task to the background.
2. Waits briefly for the background transition.
3. Uses Android's launcher intent to bring the same installed app to the
   foreground.
4. Waits for the integration test to complete its assertions.

The test verifies the Flutter lifecycle observer reports paused then resumed,
the same database adapter remains open, the pre-background row is readable,
and a new post-resume write succeeds.

The scenario runs on the Android emulator lane. It is explicitly skipped on
iOS; M32 continues to cover Flutter lifecycle notifications on the iOS
simulator.

## Evidence boundary

This verifies an Android emulator task background/foreground transition in
the generated integration host. It does not establish iOS OS-driven
backgrounding behavior, physical-device behavior, process-death recovery,
power-loss durability, memory-pressure termination, multi-process writer
coordination or filesystem-fault recovery. It does not prove behavior when
Android kills the process while backgrounded.

The method channel and generated Android activity code exist only in the
temporary CI host; there is no production adapter API or platform-specific
lifecycle policy. Database lifecycle ownership remains with the application
host.
