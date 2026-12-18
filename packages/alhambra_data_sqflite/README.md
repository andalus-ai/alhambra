# alhambra_data_sqflite

Optional Flutter SQLite adapter for the shared `alhambra_data` database
contracts. Android and iOS use the native `sqflite` plugin.

## Install

Add this package only to a Flutter application that needs local SQLite:

```yaml
dependencies:
  alhambra_data:
    path: ../alhambra_data
  alhambra_data_sqflite:
    path: ../alhambra_data_sqflite
```

## Compose from the host

```dart
final database = SqfliteDatabase(
  path: '/host-selected/location/app.sqlite',
  version: 1,
  onCreate: (transaction, version) async {
    await transaction.execute(
      'CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)',
    );
  },
);

await database.open();
```

The host owns the path, schema, migration policy, tenant/user partitioning,
encryption and backup policy. The optional `onConfigure` callback exposes the
sqflite connection for adapter-specific setup such as `PRAGMA busy_timeout`;
create and upgrade callbacks use the shared `DatabaseTransaction`
contract. The adapter does not infer or create product schemas. For
app-managed directories, resolve a safe platform path in the application
composition root and pass it into the adapter.

## Contract and transaction rules

- Implements `alhambra_data.Database` and passes a scoped
  `DatabaseTransaction` into transaction callbacks.
- Use the callback's transaction handle for every statement in that callback;
  do not call the outer database from inside the transaction.
- Calls through one adapter instance are serialized, including close.
- Connection sharing defaults to sqflite's single-instance-per-path behavior.
  Set `singleInstance: false` only when the host deliberately owns independent
  connection coordination.
- Named parameters (`:name`) are converted to positional bindings without
  rewriting quoted strings or SQL comments. Values are never interpolated.
- A transaction handle becomes invalid after its callback completes.
- Schema callbacks are host supplied and run under sqflite's schema transaction.

## Platform boundary

- Android/iOS are the intended native targets through `sqflite`.
- macOS may work through the upstream plugin, but is not part of this package's
  initial support claim.
- Desktop tests inject `sqflite_common_ffi`; this does not establish Android or
  iOS device durability.
- Web, cross-device sync, encryption-at-rest and backup guarantees are not
  provided.
- There is no silent fallback to SharedPreferences or in-memory storage.

See [Mobile SQLite adapter readiness M16](../../Docs/MOBILE_SQLITE_ADAPTER_READINESS_M16.md)
for the acceptance gates and platform evidence requirements.
