# sqflite close failure recovery M28

## Goal

M28 verifies the adapter's existing behavior when a close request fails while the underlying SQLite handle remains open. The failure is injected by a test-only `sq.Database` decorator; production adapter code and lifecycle contracts remain unchanged.

## Scenario

- Open a file-backed SQLite database through the FFI factory.
- Make the first delegated `close()` request fail before closing the real handle.
- Queue a query behind the failed close and verify it completes successfully.
- Verify `isOpen` remains true because the underlying handle is still open.
- Retry close, reopen the same adapter instance, and verify committed data remains available.

## Design decision

A failed close does not prove that the underlying connection was released. Retaining the handle when `database.close()` throws is safer than discarding a potentially live handle and pretending the adapter is closed. The serialized queue still allows callers to observe the close error and then deliberately retry. No automatic retry is performed.

## Validation boundary

The deterministic failure decorator runs in the file-backed FFI test suite. It models a close failure before the underlying handle is closed. It does not simulate a native plugin that releases a handle and then reports an error, physical-device behavior, process death, power loss, or filesystem faults. Native Android/iOS integration continues to cover ordinary lifecycle behavior, not injected native close failures.
