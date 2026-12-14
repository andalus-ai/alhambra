# Plugin navigation SharedPreferences host adapter M19

## Goal

M18 defined a versioned navigation-preference codec and a host-supplied
key/value boundary. M19 removes the remaining adapter duplication by bridging
that boundary to Alhambra's existing `alhambra_data` `KeyValueStore`
contract.

## Composition

The host can compose the existing SharedPreferences adapter:

```dart
final keyValueStore = await SharedPrefsKeyValueStore.create();
final backend =
    KeyValueStorePluginNavigationPreferenceBackend(keyValueStore);
final preferences = VersionedPluginNavigationPreferenceStore(backend);
```

Required host dependencies for this composition are the local
`alhambra_data` and `alhambra_data_prefs` packages. A host using another
database-backed implementation can pass that implementation directly as a
`KeyValueStore`; plugin API, runtime and UI remain storage-provider-neutral.

## Guarantees and limits

- The adapter forwards read/write/remove calls and preserves storage failures.
- The M18 wrapper continues to namespace keys, version values, migrate valid
  legacy paths and reject query-bearing or non-path values.
- Only canonical destination paths are stored; query state and business
  payloads are excluded.
- Controller restoration must still validate the live contribution owner,
  navigation context and trusted active workspace.
- The adapter does not add encryption, transactions, cross-process locking,
  multi-device synchronization or stronger durability than the selected
  `KeyValueStore` implementation provides.
- The starter demonstrates composition; each production host remains
  responsible for wiring restore/persist into its authenticated session and
  lifecycle.

## Validation

The starter test exercises the adapter against the shared in-memory
`KeyValueStore` contract, including error propagation. This is a unit-level
contract test, not proof of platform persistence. The repository's existing
`alhambra_data_prefs` Android integration test exercises the real
SharedPreferences platform plugin, but M19 does not claim equivalent native
integration coverage for every target platform.

## Ownership

The adapter lives in the Flutter application host. Do not move
`SharedPreferences`, `alhambra_data` or preference lifecycle dependencies
into `alhambra_plugin_api`, `alhambra_plugin_runtime` or `alhambra_ui`.
