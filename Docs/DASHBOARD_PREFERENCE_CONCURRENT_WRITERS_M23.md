# Dashboard preference independent writers M23

## Goal

M23 verifies that optimistic concurrency is enforced across distinct SQLite
connections, not merely across concurrent calls serialized by one adapter
instance.

## Scenarios

The file-backed SQLite FFI conformance suite and native sqflite integration
suite open two `SqfliteDatabase` instances against the same database path with
`singleInstance: false`. Both instances use the existing
`SqliteDashboardPreferenceStore`.

1. **Concurrent create-only writes:** both writers submit a preference with a
   null expected revision. Exactly one must succeed; the other must return a
   conflict containing the winning persisted revision and preference.
2. **Concurrent stale updates:** both writers read the same current revision
   and then submit different updates with that revision. Exactly one must
   succeed; the other must return a conflict containing the winner's current
   snapshot.
3. The final stored value must be one complete submitted value, never a
   mixture or a lost update.

The tests deliberately use independent database handles. The per-instance
operation queue from M15 cannot coordinate these handles; correctness must
come from SQLite transaction isolation and the conditional compare-and-set
write already implemented by the preference store.

## Scope and ownership

- No new storage interface, process-wide Dart mutex, or duplicate preference
  store is introduced.
- The host still owns database path, connection lifecycle, trusted tenant and
  user/workspace scope, and authorization.
- `singleInstance: false` is used only by these concurrency tests to ensure
  the test really opens separate connections. Normal host composition may keep
  sqflite's default connection-sharing behavior.
- The test expects exactly one winner and one conflict; it does not prescribe
  which writer wins.

## Validation status and known baseline blockers

M22 was merged, but its workflow runs did not pass. Inspection of the failed
jobs found independent repository blockers that must not be represented as
successful M22 evidence:

- The native integration build imports the plugin host and currently fails
  compiling existing `alhambra_plugin_runtime` sources, including unresolved
  `PluginRecoveryJobArchiveRetentionDisposition` references and invalid
  const-constructor validation in the recovery archive migration source.
- The Plugin Host Starter web build fails in existing Gantt UI code where
  `_GanttActionButton` call sites pass a `key` argument not accepted by its
  constructor.
- Existing broad package formatting gates report numerous files needing
  formatting; analyzer and package architecture jobs also report unrelated
  pre-existing package/source-boundary issues.

M23 adds both file-backed FFI and native integration coverage, but no result is
claimed until the relevant checks pass. The native lane remains blocked by
repository compilation failures outside this M23 test. The FFI lane should be
used to isolate the preference-store concurrency contract while those
repository blockers are addressed.

## Evidence boundary

A passing FFI test demonstrates SQLite file-backed behavior in that runner,
not Android/iOS plugin behavior. A passing emulator/simulator test demonstrates
the tested native plugin and OS environment. Neither proves physical-device
behavior, cross-process writers in separate operating-system processes,
network filesystems, distributed locking, power-loss guarantees or universal
durability.
