# ky_project_sqlite

Optional SQLite persistence adapter for the Project portfolio read contract.

## Responsibility

- Implements the existing `ProjectPortfolioReadPort`.
- Uses the shared `alhambra_data.Database` abstraction.
- Applies tenant and workspace predicates inside every read query.
- Reads tenant/workspace identity from persisted SQL columns, not request values.
- Persists the complete immutable portfolio projection as a versionable JSON payload.

This package is optional. Project hosts that use a remote API or another
backend should implement the same read port in their host integration and
must not depend on this package.

## Host composition

The host owns the database lifecycle, path, connection configuration,
encryption, backup/restore, schema migration orchestration and authorization.
Open the database before initializing this adapter:

```dart
final database = Sqlite3Database('/host-selected/path/alhambra.sqlite');
await database.open();

final projectStore = SqliteProjectPortfolioReadPort(database);
await projectStore.initialize();

final authorizedPort = AuthorizedProjectPortfolioReadPort(
  delegate: projectStore,
  authorization: authorizationService,
  context: authenticatedProjectContext,
);
```

For Flutter mobile hosts, the same adapter accepts `SqfliteDatabase`; for
Dart VM/desktop/server hosts it accepts `Sqlite3Database`. The adapter does
not open or close either connection. The host must select a platform-supported
database implementation and verify its durability on target devices.

## Write boundary

`saveRecord` and `deleteProject` are low-level persistence primitives, not
domain commands or authorization. The host must authorize writes before
calling them and should normally invoke them from a Project command handler
that owns validation, revisions, audit and transactional outbox behavior.
This package does not expose a write UI or register a plugin command.

## Security

Every portfolio query constrains both `tenant_id` and `workspace_id` in SQL.
The returned identity fields are projected from those persisted columns.
Composite primary keys isolate equal project IDs across workspaces/tenants.
SQL values are bound parameters. A malformed payload fails the query instead
of being silently mapped to an empty portfolio.

The adapter is not an authorization service, does not establish membership,
and does not provide database row-level security. Wrap it in
`AuthorizedProjectPortfolioReadPort` and ensure the host authorizes every
operation. A local database file is not a security boundary against an actor
who can modify that file directly.

## Limitations

- The current read-port contract returns the full workspace portfolio. Cursor
  pagination and filtering require a later versioned contract change.
- The JSON payload is a package-owned projection, not the canonical Project
  write model or event store.
- The package creates its table/index but does not own database-global schema
  versioning or migration orchestration.
- No encryption-at-rest, cross-device sync, backup or device durability claim
  is made by this package.


## Cursor codec

Paged reads are enabled by passing a host-owned
`ProjectPortfolioCursorCodec` to `SqliteProjectPortfolioReadPort`. The codec
must authenticate the complete cursor claims (for example with a host-managed
HMAC key) and reject tampered tokens. This package intentionally does not
generate or persist signing keys.

The optional `ProjectPortfolioPageReadPort` supports bounded keyset pagination
with a fixed ordering and SQL-side tenant/workspace and name/summary filters.
The original full-list `ProjectPortfolioReadPort` remains available unchanged.
Each page request still requires host authorization. The first implementation
uses a live dataset, not a repeatable snapshot.
