# alhambra_data_sqflite package instructions

These rules supplement the repository root `AGENTS.md`.

- This is an optional Flutter adapter implementing the existing
  `alhambra_data.Database` and `DatabaseTransaction` contracts. Never create
  parallel database interfaces.
- Keep Flutter and `sqflite` dependencies inside this package. Do not add
  dependencies from `alhambra_data`, plugin API/runtime or UI into this
  adapter.
- The application host owns the database path, schema, migration policy,
  tenant/user partitioning, encryption and backup policy.
- Serialize calls made through one adapter instance. Transaction callbacks
  must use only the supplied scoped transaction handle; escaped handles must
  fail after callback completion.
- Bind values through SQL arguments. Never interpolate values into SQL.
  Named-parameter rewriting must preserve quoted literals and comments.
- Do not silently fall back to memory or preferences after a database failure.
- FFI tests are contract tests only. Do not infer Android/iOS durability,
  lifecycle or multi-process guarantees from them.
- Run Flutter formatting, analysis and the full package test suite. Add
  device/emulator evidence before claiming platform support.

## Native integration verification

- Keep native plugin tests under `.github/integration_tests/alhambra_data_sqflite/`; generate temporary host boilerplate on CI rather than committing generated application scaffolding into this reusable package.
- Run the same integration scenario independently on Android and iOS simulators. A passing FFI test is not native plugin evidence.
- The native smoke test must cover plugin registration, bound writes, transaction rollback, close/reopen using a new adapter instance, and cleanup.
- Report simulator evidence separately from physical-device, process-restart, multi-process, backup, encryption and production durability claims.
- Do not update supported-platform claims unless the corresponding native workflow lane has actually passed.

## Process restart recovery M21

- Verify process-death recovery with two distinct launches of the same installed app identity; do not describe database-handle close/reopen as process-restart evidence.
- Persist the M21 test value through the native sqflite adapter, externally terminate the app process, then verify the value from a fresh app process.
- Do not uninstall the generated app or clear app data between write and verify phases.
- Keep process restart claims bounded to the tested emulator/simulator environment. This does not prove power-loss, interrupted-transaction, physical-device or cross-process writer guarantees.


## Interrupted transaction recovery M22

- Native integration coverage must inject a deterministic callback failure only after the underlying transaction has successfully executed a mutation; an exception before SQL execution does not prove rollback atomicity.
- Verify the mutation is absent both before and after closing/reopening a new adapter instance, and verify the connection/database remains usable for a later committed write.
- Keep fault injection test-only. Do not add runtime fault-injection flags or expose native database internals solely for tests.
- Report emulator/simulator evidence separately from power-loss, arbitrary process-kill timing, filesystem corruption, physical-device and cross-process concurrency guarantees.


## Independent connection concurrency M23

- Exercise two `SqfliteDatabase` instances against the same file with `singleInstance: false` when verifying independent connection behavior; one adapter instance's FIFO queue is not cross-connection coordination.
- Verify competing create-only transactions and competing conditional updates from one observed revision. Assert exactly one success and one conflict, with the losing result reporting the persisted winner.
- Do not infer cross-process, distributed, network-filesystem or power-loss guarantees from same-process independent-connection tests.


## SQLite contention behavior M24

- Keep lock contention visible to callers; do not introduce blanket retries
  around database transactions or writes with an ambiguous commit outcome.
- Verify a second independent connection can hold a write lock, the attempted
  preference write fails without changing committed state, and an explicit
  retry after lock release succeeds.
- Do not claim native platform or cross-process lock behavior from FFI-only
  contention coverage. Connection busy-timeout configuration remains host
  owned.


## Adapter error recovery M25

- A failed SQL operation or transaction callback must complete its caller
  with the original error without leaving the serialized operation queue
  rejected or permanently blocked.
- Queue a subsequent read behind a failing operation and verify it completes
  after the failure. Verify transaction rollback leaves committed rows intact.
- Verify the same adapter can be closed repeatedly, reopened repeatedly, and
  queried again after recoverable errors.
- Keep recovery tests on FFI and native Android/iOS lanes; report those
  evidence sources separately. Do not infer recovery from arbitrary process
  termination, filesystem corruption, or hardware failure.


## Initialization and migration failure recovery M26

- Test `onCreate` and `onUpgrade` failures after a schema mutation has
  succeeded, then verify the backend rolls back the incomplete schema/version.
- Retry `open()` on the same adapter instance after the failed open; verify
  initialization or migration completes once the failure condition is removed.
- Verify the committed schema and `user_version` after retry, not merely that
  `open()` returns successfully.
- Keep the same scenarios in file-backed FFI tests and native Android/iOS
  integration tests. Report those lanes separately.
- Do not claim recovery from process death during an open/migration, power loss,
  filesystem-full conditions, corruption or hardware faults from callback
  exception tests.


## Connection lifecycle race safety M27

- Exercise overlapping `open()`, `close()` and reopen requests against one
  adapter instance, including an open held inside `onConfigure` while later
  lifecycle requests are queued.
- Verify the serialized request order, connection configuration count, final
  `isOpen` state and ability to query persisted data after each sequence.
- Verify repeated concurrent closes are safe and concurrent opens do not
  create duplicate configured connections.
- Run the lifecycle scenario in file-backed FFI tests and native Android/iOS
  integration tests; report those evidence lanes separately.
- Do not infer multi-process lifecycle coordination, abrupt process-death
  recovery or hardware-failure behavior from same-instance request tests.


## Close failure recovery M28

- Inject a deterministic failure on the first adapter close attempt without closing the delegated connection. Verify the adapter retains an accurate open state and queued operations can still use the connection.
- Verify a later close succeeds, a subsequent open succeeds, and committed data remains available.
- Keep close-failure injection in tests; do not add runtime fault flags or a production-only close abstraction solely for testability.
- Distinguish a close request that fails while the underlying handle remains open from an ambiguous native close failure where the backend may already have released the handle. Do not claim the latter is covered by the FFI decorator test.


## Ambiguous close outcome recovery M29

- Inject the outcome where the delegated close succeeds and releases the underlying connection, but the adapter-facing close future reports an error.
- Verify `isOpen` reflects the closed delegate, operations queued before recovery fail predictably, and a subsequent serialized `open()` replaces the stale closed handle.
- Verify committed file-backed data remains available after reopening the same adapter instance.
- Keep the failure injection test-only and distinguish this FFI scenario from native plugin close semantics; do not infer arbitrary native error timing or physical-device recovery.


## Repeated lifecycle stress and recovery M30

- Repeatedly exercise close failures both before handle release and after
  handle release, followed by deliberate retry or serialized reopen.
- Queue reads behind close/reopen operations and assert the expected success
  or closed-handle failure according to FIFO request order.
- After every recovery, verify all previously committed rows and the final
  adapter state; do not treat an exception as proof that the underlying handle
  remains open or has been released.
- Keep injected close outcomes test-only. Stress coverage does not establish
  native plugin close-error behavior, physical-device reliability, power-loss
  durability, multi-process lifecycle coordination or filesystem-fault
  recovery.


## Native lifecycle stress M31

- On Android and iOS native integration lanes, repeat same-instance batches of
  bound writes followed by queued close/reopen/read requests against the real
  sqflite plugin.
- Assert FIFO ordering by checking that each queued read observes every write
  from the preceding batch, and verify ordered row values after each cycle.
- Verify repeated concurrent close and open requests leave one usable adapter
  state and all committed rows intact.
- Keep native plugin coverage distinct from FFI fault-injection tests. This
  scenario exercises successful native lifecycle operations; it does not
  simulate native close failures, process death, power loss, physical devices,
  cross-process writers or filesystem corruption.


## App lifecycle resume M32

- Keep the Flutter lifecycle transition scenario in a dedicated native
  integration test and run it on both Android and iOS native lanes.
- Verify the observer receives inactive, paused and resumed notifications in
  order; after resume, verify the retained native database connection can read
  committed rows and accept a new committed write.
- Be explicit that test-binding lifecycle dispatch is not OS-driven
  backgrounding, suspension, process scheduling, process death or power-loss
  evidence. Keep the separate M21 process-restart scenario distinct.
- Do not add automatic database close/reopen policy to the adapter; lifecycle
  ownership remains with the application host.


## Android OS background and foreground M33

- Keep OS-driven Android task background/foreground coverage in the generated
  integration host, not in the reusable sqflite adapter.
- With a file-backed native database connection open, move the Android task
  to the background and foreground it again; assert the observer receives
  paused then resumed, the same adapter remains open, committed data is
  readable and a new write succeeds.
- Keep the Android-only evidence explicit. An iOS test skip is not iOS
  background/foreground evidence; M32's test-binding lifecycle scenario is a
  separate, narrower check.
- Do not infer process-death, memory-pressure, physical-device, power-loss,
  cross-process or filesystem-fault guarantees from a task transition test.


## Android interrupted transaction process kill M35

- Commit a baseline row, begin a native sqflite transaction, execute a mutation,
  and externally force-stop the Android app while the transaction callback is
  still pending and before commit.
- Relaunch the same installed app without clearing app data; verify the
  baseline row survives, the uncommitted mutation is absent, and a subsequent
  committed write succeeds.
- Keep this deterministic Android emulator checkpoint separate from callback
  exception rollback tests and from power-loss or arbitrary kill-timing claims.
- Do not add production fault-injection switches or adapter lifecycle policy
  to support the test.


## Android SQLite recovery integrity verification M36

- After M35's fresh-process recovery from an interrupted native transaction,
  run `PRAGMA integrity_check` and require the result to be exactly `ok`
  before trusting recovered rows.
- Repeat the integrity check after a new committed write, then verify the
  expected committed-row set and continued database usability.
- Keep the check in the Android native integration test; do not add a
  production integrity-check policy or change the host-selected journal mode.
- A successful integrity check is structural evidence at the observation
  point only; it does not prove power-loss durability, physical-device
  reliability, arbitrary kill timing, corruption repair or cross-process safety.


## Android repeated process-kill recovery M37

- Repeat the M35 deterministic Android force-stop checkpoint across three
  distinct app-process write/verify cycles using one app-private database.
- After every relaunch, require `PRAGMA integrity_check` to return exactly
  `ok`, verify the interrupted transaction mutation is absent, and verify
  all earlier committed recovery markers remain.
- Commit one recovery marker per cycle and repeat the integrity check after
  that write; clean up the database only after the final verification.
- Keep this Android emulator evidence separate from arbitrary kill timing,
  power-loss durability, physical-device reliability, WAL-specific behavior,
  iOS process termination, cross-process writers and corruption repair.
- Do not add production fault-injection flags, journal-mode overrides or
  automatic retry/lifecycle policy to support the scenario.
