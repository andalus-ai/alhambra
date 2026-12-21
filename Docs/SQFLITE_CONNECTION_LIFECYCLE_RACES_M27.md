# sqflite connection lifecycle race safety M27

## Goal

M27 verifies that concurrent lifecycle requests on one
`SqfliteDatabase` instance remain serialized and leave a usable, predictable
connection state.

## Scenarios

- Hold the first open inside `onConfigure`, then enqueue a duplicate open,
  close and reopen before allowing configuration to finish.
- Verify the queued requests complete in order: the first open configures once,
  the duplicate open is a no-op, close releases that connection, and the
  subsequent open configures a new connection.
- Issue repeated concurrent closes and verify the adapter is closed.
- Issue several concurrent opens and verify only one new connection is
  configured and the adapter remains usable.
- Query persisted data after each sequence to ensure lifecycle transitions did
  not discard the database contents.

## Validation lanes

The package test uses file-backed SQLite FFI. The native integration test runs
the same lifecycle sequence through the actual sqflite plugin in generated
Android and iOS hosts. The existing native integration runner already executes
the expanded low-level adapter test file.

## Evidence limits

These tests cover ordered lifecycle requests within one adapter instance.
They do not establish cross-process lifecycle coordination, multi-isolate
ownership, abrupt process-death recovery, power-loss durability, or behavior
under hardware and filesystem faults.
