# Native sqflite lifecycle stress M31

## Goal

M31 adds repeated lifecycle stress coverage against the real sqflite plugin on
Android and iOS. It complements M27's single overlapping-open scenario and
M30's FFI close-failure injection without conflating those evidence sources.

## Native scenario

The existing generated-host runner already executes
`.github/integration_tests/alhambra_data_sqflite/sqflite_native_integration_test.dart`
on both Android and iOS. M31 adds a test that:

- Opens one native `SqfliteDatabase` instance and creates a file-backed table.
- Repeats twelve batches of four bound writes.
- Queues close, reopen and a read immediately after each batch of writes.
- Verifies the queued read observes every preceding write and the adapter is
  open after the sequence.
- Verifies each cycle's values in insertion order.
- Exercises repeated concurrent close requests and repeated concurrent open
  requests after the cycles, then verifies all 48 rows remain committed.

No runner or workflow changes are needed because the existing native runner
already copies and executes this integration test file on both platforms.

## Design decision

No production adapter change is made. The test checks the existing per-instance
FIFO queue with the actual Android/iOS plugin. It does not inject a synthetic
native close failure or add retries, lifecycle wrappers or platform-specific
fallback behavior.

## Evidence boundary

A passing Android emulator or iOS simulator lane proves this scenario only in
that environment. It does not prove physical-device reliability, native close
failure recovery, process-death recovery, sudden power-loss durability,
cross-process concurrent writers, filesystem-full behavior or corruption
recovery. FFI results and native simulator results must be reported separately.
