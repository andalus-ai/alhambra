# Mobile SQLite adapter readiness M16

## Decision

Do not claim that `alhambra_data_sqlite` supports Android or iOS. Its current implementation is built on the synchronous `sqlite3` package and its own package documentation currently describes desktop/server targets. M15 serializes operations on one connection, but it does not change the native-library packaging or platform support boundary.

The next implementation should be a separate optional Flutter adapter package, tentatively named `alhambra_data_sqflite`, backed by the Flutter SQLite platform integration (`sqflite`). It must implement the existing `alhambra_data.Database` contract and must not fork that contract or make Flutter a dependency of `alhambra_data`.

This is an architecture/readiness milestone. No adapter package, Android/iOS build, emulator test, or durability claim is introduced here.

## Why a separate adapter

- `alhambra_data_sqlite` remains the pure-Dart/FFI implementation for its documented desktop/server environments.
- A Flutter plugin-backed SQLite implementation has a different opening, transaction, file-location and platform lifecycle model. Keeping it separate preserves optional dependencies and prevents native Flutter concerns leaking into the pure-Dart adapter.
- `alhambra_data_prefs` is a key-value adapter and cannot provide the transactional compare-and-set semantics required by `SqliteDashboardPreferenceStore`.
- `alhambra_data_sembast` is a useful existing storage option, but its current public adapter does not implement the relational `Database` transaction contract used by the dashboard preference store. Do not silently substitute it.

## Required package boundary

Proposed package: `packages/alhambra_data_sqflite`.

- Depend on Flutter and the selected SQLite Flutter plugin only inside this optional package.
- Depend on `alhambra_data` for `Database` and `DatabaseTransaction`; do not add a second SQL/database interface.
- Expose a small configuration surface for a host-supplied database name/path and schema version/open callbacks. Do not hard-code product, tenant or dashboard database names.
- Keep plugin-host/dashboard preference policy out of the adapter. The existing `SqliteDashboardPreferenceStore` should continue to depend only on `Database`.
- Do not make `alhambra_data_sqflite` a dependency of `alhambra_data`, `alhambra_plugin_api`, `alhambra_plugin_runtime`, or `alhambra_ui`.
- Do not automatically select a backend. The application composition root chooses and opens the adapter explicitly.

## Contract requirements before implementation

1. **Connection lifecycle:** opening is idempotent; close waits for queued operations; operations after close fail predictably; failed open leaves no partially usable handle.
2. **Transaction scope:** transaction callbacks receive a scoped `DatabaseTransaction`; all statements in the callback use the transaction object supplied by the plugin; escaped handles fail after callback completion.
3. **Atomic compare-and-set:** `INSERT OR IGNORE` create-only writes and revision-conditional updates execute with the authoritative reread in the same transaction.
4. **Concurrency:** serialize operations sharing one adapter instance. Separately test two adapter instances against the same file; an instance-local queue is not a cross-connection lock.
5. **Parameter binding:** preserve current named-parameter call sites or provide a documented migration. Never interpolate values into SQL strings. Reject missing parameters and test repeated names, nulls, quotes, and SQL containing colons in literals/comments.
6. **Error behavior:** preserve the original callback error if rollback also fails; surface open, migration, corruption, disk-full and transaction failures without silently switching to memory.
7. **File ownership:** accept a host-selected database location/name; do not guess a path or place tenant/user IDs in filesystem paths. Define backup, exclusion and deletion behavior with the host.
8. **Schema ownership:** the adapter does not own product schemas. Schema migrations are explicit and ordered, and unknown future schema versions fail closed.

## M17 implementation acceptance gates

### Automated tests

- Adapter contract suite shared with other `Database` implementations.
- Create/read/update/delete and parameter binding.
- Transaction commit and rollback.
- Escaped transaction-handle rejection.
- Concurrent calls on one adapter instance.
- Competing create and compare-and-set writes through two independently opened connections to the same database file.
- Close/open races and failed initialization.
- Schema upgrade, interrupted migration recovery and unknown-future-version rejection.
- Dashboard preference store conformance using the mobile adapter, including tenant and scope partitioning.

Use a deterministic SQLite test implementation for fast host-side tests where possible, but do not treat it as proof of native Android/iOS behavior.

### Platform evidence

Before advertising support, add CI/build lanes and run the adapter on Android and iOS targets. Device/emulator acceptance must verify:

- write, close, process termination/relaunch, and read-after-restart;
- migration from the previous supported schema;
- competing writers from separate database instances;
- app background/foreground lifecycle;
- file access and locking behavior on each platform;
- typed handling of unavailable storage and failed writes.

Record exact Flutter/plugin versions, target OS versions, test environment and results. Android success does not imply iOS success, or vice versa.

## Explicit non-goals

- No Web support claim. Browser storage requires a separate IndexedDB-backed adapter and browser lifecycle/concurrency tests.
- No automatic fallback from SQLite to SharedPreferences or in-memory storage.
- No cross-device synchronization, encryption-at-rest claim, backup policy or multi-process guarantee without separate evidence.
- No dashboard-specific persistence API and no new global database registry.

## Validation status

M16 changes architecture documentation only. It does not add a runtime adapter or execute platform builds. M15's connection serialization and its queued CI runs remain a separate validation item; neither establishes mobile support.
