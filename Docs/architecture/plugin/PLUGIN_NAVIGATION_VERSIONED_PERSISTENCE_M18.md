# Plugin navigation versioned persistence contract M18

## Scope and ownership

M18 adds a versioned adapter at the Flutter application-host boundary. The
plugin API, plugin runtime and `alhambra_ui` remain independent of storage
packages and storage lifecycle.

`PluginNavigationPreferenceStore` is the controller-facing logical port.
`PluginNavigationPreferenceBackend` is the narrow host-supplied string
key/value port. `CallbackPluginNavigationPreferenceBackend` adapts an
existing product storage API without introducing a dependency on a particular
database or preferences plugin.

`VersionedPluginNavigationPreferenceStore` provides:

- a dedicated storage namespace;
- a JSON envelope with schema version 2;
- in-place migration from the previous plain canonical-path representation;
- validation that only relative absolute-path destinations without query,
  fragment, authority, or backslash are stored;
- fail-closed handling of malformed and unknown future schema values;
- preservation of unknown future values so an older app does not destroy data
  written by a newer app.

The controller still validates a restored destination against its active
context, trusted workspace and live plugin registry. The storage codec is not
a route authorization layer.

## Host integration

The host should adapt the durable storage technology it already uses:

```dart
final backend = CallbackPluginNavigationPreferenceBackend(
  readValue: (key) => existingStore.readString(key),
  writeValue: (key, value) => existingStore.writeString(key, value),
  removeValue: (key) => existingStore.remove(key),
);
final navigationPreferences =
    VersionedPluginNavigationPreferenceStore(backend);
```

The example above is an integration shape; `existingStore` is supplied by the
product host and is intentionally not a dependency of this package.

A production backend must document and test its actual durability, atomicity,
concurrency, platform support, backup/restore and failure behavior. The
versioned wrapper does not itself provide disk durability, encryption,
cross-process locking, multi-device conflict resolution or transactional
semantics. Use the product's secure storage only if the host has a separate
policy requiring it; navigation destination IDs are not credentials.

## Compatibility and migration

- Legacy plain paths are validated and rewritten as schema version 2 on read.
- Unknown future versions are not interpreted and are not deleted.
- Invalid values return no preference; the original bytes are retained for
  diagnosis or a newer reader.
- The logical controller key remains partitioned by navigation context and
  trusted workspace.
- Query parameters and business payload are never persisted.
- Existing memory storage remains available for tests and examples only.

## Verification

Tests cover legacy migration, namespacing, versioned round-trip, unknown future
schema preservation and rejection of query-bearing or absolute-URL values.
These tests verify the wrapper contract only. Each concrete host backend must
add platform integration tests proving persistence across process restart and
its claimed failure/concurrency guarantees.
