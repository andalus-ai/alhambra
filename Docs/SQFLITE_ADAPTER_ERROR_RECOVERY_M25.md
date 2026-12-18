# sqflite adapter error recovery M25

## Goal

M25 verifies the lifecycle of the optional Flutter SQLite adapter after
recoverable database-operation failures. The serialized operation queue must
not become permanently blocked or remain in a failed future state.

## Behavior covered

- A SQL query error is delivered to its caller.
- A query already queued behind that failure still completes.
- A transaction callback failure rolls back its mutation.
- A query queued behind the failed transaction observes only committed data.
- The same adapter supports repeated close/open calls and remains usable.
- Native integration verifies that a connection can perform a successful
  write after a rolled-back transaction before it is closed and reopened.

No automatic retry, fallback storage engine, or new database abstraction is
introduced. The adapter's FIFO queue remains the serialization boundary for
one instance; transaction rollback remains the backend's responsibility.

## Validation lanes

The package-level test uses SQLite FFI with a file-backed database. The native
integration test uses the sqflite plugin in generated Android and iOS hosts.
A passing FFI lane proves only the Dart/FFI adapter behavior; native simulator
results must be recorded independently.

## Evidence limits

These tests cover recoverable SQL and transaction callback failures. They do
not establish recovery from power loss, arbitrary process termination during
commit, filesystem-full conditions, database corruption, hardware faults,
multi-process coordination, or production durability for every host.
