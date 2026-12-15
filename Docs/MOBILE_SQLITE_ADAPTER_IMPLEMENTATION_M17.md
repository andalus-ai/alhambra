# Flutter SQLite adapter implementation M17

## Delivered package

`packages/alhambra_data_sqflite` is an optional Flutter package backed by the
upstream `sqflite` plugin. It implements the existing
`alhambra_data.Database` and `DatabaseTransaction` contracts.

The pure-Dart `alhambra_data_sqlite` implementation is unchanged. Flutter and
native plugin dependencies are not added to the shared contract package.

## Implementation

- Host-supplied database path, optional schema version, create and upgrade
  callbacks.
- Schema create/upgrade callbacks receive the shared transaction contract.
  The optional connection-configuration callback is explicitly sqflite-specific.
- FIFO serialization of open, query, execute, transaction and close operations
  made through one adapter instance.
- Transaction callbacks receive a scoped handle; use after callback completion
  throws `StateError`.
- Named SQL parameters are converted to positional bindings. The scanner
  preserves single/double/backtick/bracket-quoted text and line/block comments.
- Values remain bound arguments; they are never interpolated into SQL.
- No automatic fallback, global registry, or product schema.

## Tests

The package contract suite uses `sqflite_common_ffi` as an injected test
factory. It covers persistence across close/reopen, host schema migration,
named binding and parser edge cases, missing parameters, commit/rollback,
escaped transaction handles, queued calls, competing independent connections
and predictable post-close errors.

These tests validate the adapter contract against SQLite through FFI. They do
not prove Android/iOS plugin registration, native lifecycle behavior, device
restart durability or multi-process concurrency.

## Platform support status

Android and iOS are the intended native targets because `sqflite` provides
platform implementations for both. This milestone does not yet claim
production-verified mobile support. Device/emulator build and restart evidence
remain required independently for Android and iOS.

## Validation

The focused GitHub Actions workflow runs Flutter dependency resolution,
formatting, analysis and the complete FFI-backed contract suite. Results are
pending until the workflow completes.
