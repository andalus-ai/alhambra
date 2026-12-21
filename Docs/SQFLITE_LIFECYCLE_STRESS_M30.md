# sqflite lifecycle stress and recovery M30

## Goal

M30 stress-tests the existing per-instance FIFO lifecycle queue across repeated close failures and recoveries. It introduces no production adapter behavior or new lifecycle abstraction.

## Scenario

A file-backed FFI test executes eight cycles. Each cycle:

1. Commits a new row.
2. Injects a close failure before the delegated connection is released.
3. Queues a read behind that close and verifies the still-live connection remains usable.
4. Deliberately retries close and reopens the same adapter.
5. Injects a close that releases the connection and then reports an error.
6. Queues a read and a recovery open in order; verifies the read fails against the closed handle and the later open succeeds.
7. Verifies every committed row remains present and ordered.

The test-only failure plan shares its close-attempt sequence across handles created by the factory, so reopening does not reset the injection schedule.

## Design decision

No production change is justified by this deterministic stress scenario. The adapter already serializes each instance's operations, retains a handle after a close error, checks the delegated handle's actual open state, and opens a replacement connection when that handle has been released. Failures remain visible to callers; retries are deliberate rather than automatic.

## Validation boundary

This is file-backed SQLite FFI coverage. It checks repeated queue ordering, state transitions and committed-data recovery in one process. It does not establish native sqflite close-error timing, physical-device behavior, cross-process lifecycle coordination, power-loss durability, filesystem-fault recovery or corruption handling. Android/iOS integration lanes remain separate evidence and must be reported only when their workflow jobs pass.
