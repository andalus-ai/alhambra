# Plugin navigation persistence race safety M17

## Scope

M17 hardens the host-owned navigation preference lifecycle in the plugin-host
starter. It does not add a persistence dependency to `alhambra_ui`, the plugin
API or the plugin runtime.

## Write ordering

`PluginNavigationController.persistSelection` snapshots the current canonical
destination and serializes store mutations. If multiple persistence requests
arrive while a write is in flight, queued obsolete snapshots are skipped and
the latest request is applied after the in-flight operation completes. A
failed write is returned to its caller but does not permanently poison the
queue; a later persistence request can proceed.

This is process-local ordering for one controller/store queue. It does not
claim cross-process locking, transactional durability or multi-device conflict
resolution. A production adapter remains responsible for its own storage
atomicity and durability guarantees.

## Restore race protection

`restoreSavedSelection` captures the controller selection revision and
preference scope before reading. If the user changes destination, the trusted
workspace changes, or the controller is disposed while the read is pending,
the stale result is discarded. A saved route is still parsed and passed through
the normal live-registry, owner, context and workspace checks.

The host should invoke restoration after its trusted identity/workspace scope
is established and after the relevant plugin contributions have been
activated. If activation is incomplete, the host can retry restoration after
the runtime becomes ready; unavailable plugin IDs are never treated as proof
of access.

## Persistence contract

- Store only canonical destination identity; query parameters and business
  payload remain excluded.
- Keep preference keys partitioned by navigation context and trusted workspace.
- Route aliases remain host-owned and are applied by the same live-validated
  restoration path, allowing a saved old route to migrate safely.
- Persistence is optional convenience state, not a source of workspace
  membership, identity or authorization.
- Backend authorization remains authoritative for every protected operation.

## Verification

The preference tests cover stale asynchronous reads across workspace changes
and serialization of rapid persistence requests. Run from
`examples/plugin_host_starter`:

```sh
flutter test
flutter analyze
```

CI is authoritative. Do not infer durable storage guarantees from the in-memory
reference adapter or these process-local race tests.
