# alhambra_plugin_host package instructions

These rules supplement the repository root `AGENTS.md`.

- Keep host composition contracts outside `alhambra_ui`; the UI package remains presentation-only.
- Dashboard preferences are host-owned configuration, not authorization grants or plugin manifests.
- Partition every preference by product, dashboard, tenant and explicit user/workspace scope. Never infer trusted scope from a client-controlled preference payload.
- Store only stable section IDs and order. Do not persist widget instances, query results, credentials, tenant authority or plugin payloads.
- Production stores must implement atomic compare-and-set using opaque revisions. A stale write must return the current snapshot and must not overwrite it.
- Keep schema migrations pure, deterministic, sequential and explicit. Reject unknown future versions and missing migration steps.
- In-memory adapters are test/reference implementations only; never claim cross-process or crash durability.
- Do not introduce a second settings system. Integrate the preference port with the host's chosen settings/persistence service at the composition boundary.
- The SQLite dashboard adapter must use the existing `alhambra_data` Database transaction contract; do not replace it with a private key-value store.
- Initialize the preference table only after the host database is open. Share the database through the composition root.
- Use a backend with real transaction isolation and durable commits before claiming atomic compare-and-set. In-memory mocks do not prove restart or cross-process safety.
- Keep SQLite/platform support claims separate; validate native storage, restart recovery and concurrent writers on each target platform.
- Run formatting, analysis and focused package tests; report actual results and do not infer CI success.
- Do not claim cross-platform dashboard preference support from package availability alone. Verify the exact backend implementation, transaction semantics and platform CI/device/browser evidence.
- SharedPreferences and other basic key-value adapters do not satisfy atomic compare-and-set unless a backend-specific atomic primitive and concurrency tests prove it.
- Keep platform support explicit: current SQLite and Sembast I/O adapters must not be advertised for Web or mobile without separate build and runtime evidence.
- If a target has no qualified backend, fail clearly rather than silently downgrade to volatile storage or last-write-wins behavior.

## Optional sqflite preference-store conformance

- Keep `alhambra_data_sqflite` a dev/test-only dependency of this package; the host runtime must not force native SQLite on products that do not select it.
- Exercise the existing `SqliteDashboardPreferenceStore` against the shared `alhambra_data.Database` contract using the optional sqflite adapter and FFI factory.
- Cover file-backed close/reopen, create-only conflicts, stale revision conflicts, tenant/user/workspace partitioning and explicit codec migrations.
- Do not duplicate the preference-store implementation for sqflite. The same store must work with any qualified Database backend.
- FFI conformance does not establish native plugin registration, process-kill durability or cross-process safety; retain independent Android/iOS evidence gates.

## Native dashboard preference integration M20

- Native Android/iOS integration tests must instantiate the real `SqfliteDatabase` plugin adapter and the existing `SqliteDashboardPreferenceStore`; do not substitute FFI or an in-memory fake.
- Verify committed preference reload after closing and reopening the native database, create-only conflict behavior, stale-revision rejection, and tenant/user/workspace partition isolation.
- Keep `alhambra_plugin_host` as a dependency of the generated integration host only; do not add `alhambra_data_sqflite` as a runtime dependency of the host package.
- Keep integration tests in the native platform workflow and ensure pull-request path filters include their source files.
- Simulator/emulator evidence does not prove physical-device behavior, process-kill recovery, multi-process locking, encryption-at-rest, backup/restore or universal durability.


## Native process restart recovery M21

- Treat process-restart testing as a distinct gate from database connection close/reopen.
- Use a two-phase native integration test: commit through the real sqflite adapter, externally terminate the generated app process, relaunch the same app identity without clearing app data, then verify from a new process.
- Keep the process orchestration in the native integration runner; do not add app lifecycle or process-control APIs to the reusable host package.
- A passing simulator/emulator test covers only committed-data recovery in that environment, not sudden power loss or interrupted in-flight transactions.


## Native interrupted-write recovery M22

- Keep deterministic transaction fault injection in the native integration test harness; do not add production fault hooks to the preference store or host runtime.
- Exercise the existing `SqliteDashboardPreferenceStore` through a test-only `Database` decorator that throws after a successful SQL mutation inside the real native transaction.
- Assert the failed write leaves no partial preference after rollback and after opening a new database adapter instance; then verify a subsequent valid write succeeds.
- Keep this distinct from M21 committed-data process restart recovery. Neither test alone proves power-loss, physical-device, cross-process-writer or universal durability guarantees.


## Independent SQLite preference writers M23

- Verify compare-and-set using at least two distinct database adapter instances opened against the same file with connection sharing disabled; same-instance concurrency only exercises the adapter's local operation queue.
- Test concurrent create-only writes and concurrent updates from the same previously loaded revision. Exactly one writer may succeed; every losing writer must receive the authoritative current snapshot.
- Keep the winner nondeterministic in tests. Assert exactly one success, one conflict, and that the stored value/revision match the winner without partial or mixed state.
- SQLite transaction isolation and the conditional revision predicate are the concurrency boundary. Do not add a process-wide Dart mutex as a substitute for database-level correctness.
- Keep FFI file-backed evidence separate from native Android/iOS evidence and from cross-process/distributed-locking claims.


## SQLite contention and retry safety M24

- Surface SQLite busy/locked failures to the caller; do not hide them behind
  automatic retries around a transaction with an uncertain commit outcome.
- A failed contention attempt must leave the last committed preference intact.
  After contention is resolved, callers may reload and deliberately retry with
  a current revision.
- Never refresh an expected revision automatically as part of retry; doing so
  can overwrite a concurrent user's update.
- Keep retry policy backend-specific, bounded and limited to failures proven
  to occur before commit. FFI lock tests do not establish native Android/iOS or
  cross-process guarantees.
