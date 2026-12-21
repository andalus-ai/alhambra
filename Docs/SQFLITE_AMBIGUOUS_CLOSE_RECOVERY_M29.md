# sqflite ambiguous close outcome recovery M29

## Goal

M29 covers the ambiguous outcome where the underlying database connection is actually closed, but the adapter-facing `close()` future still reports an error. This is distinct from M28, where the close failed before releasing the handle.

## Scenario

- Use a test-only decorator around file-backed SQLite FFI.
- On the first close, delegate to the real database close and then throw an injected error.
- Verify the adapter reports `isOpen == false` through the closed delegate.
- Queue a query before a recovery `open()` and verify it fails with the predictable closed-database state error.
- Verify the queued reopen succeeds, replaces the stale closed handle, and committed data remains readable.

## Design decision

No production code change is required for this observed contract: `isOpen` consults the underlying handle, `open()` opens a new connection when that handle is closed, and the serialized queue preserves the order of close, rejected operation and reopen. The original close error remains visible to the caller; no blind retry is added.

## Validation boundary

The test simulates a close-after-release error using SQLite FFI. It proves the adapter's state and recovery behavior for this controlled ordering, not the exact error timing or connection-cache behavior of every native sqflite platform implementation. Native Android/iOS close-error injection, physical-device testing, process death, power loss and filesystem faults remain outside this milestone.
