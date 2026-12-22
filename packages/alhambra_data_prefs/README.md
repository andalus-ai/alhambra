# alhambra_data_prefs

Optional Flutter adapter implementing the shared `alhambra_data.KeyValueStore`
contract with the `shared_preferences` plugin.

## Ownership and composition

The package owns only the translation between string key/value operations and
`SharedPreferences`. It does not own application settings schemas, key
namespacing, tenant/user scoping, migrations, secret storage, backup policy or
cross-device synchronization. The host chooses those policies and registers
the adapter in its composition root.

Add the package only to a Flutter host that needs this backend:

```yaml
dependencies:
  alhambra_data:
    path: ../alhambra_data
  alhambra_data_prefs:
    path: ../alhambra_data_prefs
```

Create an initialized adapter during host bootstrap:

```dart
final preferences = await SharedPrefsKeyValueStore.create();
// Inject preferences wherever the host requires KeyValueStore.
```

The host may instead initialize `SharedPreferences` itself and pass the
instance to `SharedPrefsKeyValueStore`. The adapter stores strings only;
encode structured values at the owning application boundary.

## Boundaries

- This is a convenience/preferences store, not a credential or encryption
  boundary. Use the dedicated secure-store capability for secrets.
- Key prefixes and scope isolation are host responsibilities; this adapter
  does not add tenant or user partitioning.
- It does not provide transactions, compare-and-set, multi-writer
  coordination, an application schema or a synchronization protocol.
- Do not treat a successful method call as proof of backup, restore or
  cross-device durability on every target.

## Verification

Run `flutter analyze` and `flutter test` from this package directory.
Focused package test: `test/shared_prefs_key_value_store_test.dart`.
The repository also contains an Android integration-test fixture under
`.github/integration_tests/alhambra_data_prefs/`; a fixture or workflow
definition is not a current device-run result. Check the corresponding
Actions run before making platform verification claims.
