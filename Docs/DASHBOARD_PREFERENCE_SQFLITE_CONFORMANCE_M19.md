# Dashboard preference sqflite conformance M19

## Purpose

M19 runs the existing `SqliteDashboardPreferenceStore` against the optional
Flutter `SqfliteDatabase` adapter. It does not introduce a second preference
store or change the production persistence contract.

## Coverage

The host package test suite injects `sqflite_common_ffi` into
`SqfliteDatabase` and exercises the same shared `alhambra_data.Database`
contract used by the native plugin:

- preference save, close, reopen and reload from a file-backed database;
- create-only compare-and-set conflict preserving the original value;
- stale revision rejection and current-revision update;
- tenant and user/workspace scope partitioning;
- explicit legacy payload decoding through the existing versioned codec.

The existing `SqliteDashboardPreferenceStore` implementation remains the
single SQL preference adapter. The new test is an additional backend
conformance lane, not a replacement for the existing pure-Dart SQLite tests.

## Ownership and boundaries

- The application host still derives trusted tenant and user/workspace scope.
- The host owns the database path, encryption, backup and lifecycle.
- The preference store owns only its stable preference table and CAS semantics.
- The sqflite adapter remains optional and is not added to `alhambra_plugin_host`
  runtime dependencies.
- FFI-backed conformance proves SQL adapter behavior against SQLite through
  the injected FFI factory; it does not prove native Android/iOS plugin
  registration, process-kill durability or cross-process safety. Those remain
  separate native/platform gates.

## Validation

The existing Plugin Host Starter workflow runs package analysis and tests for
`alhambra_plugin_host`. M19 adds the sqflite-backed conformance test to that
package's test suite. Record the actual workflow result before treating this
milestone as validated.
