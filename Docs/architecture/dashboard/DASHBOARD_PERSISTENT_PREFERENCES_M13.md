# Dashboard Persistent Preferences M13 — SQLite adapter

## Purpose

M13 supplies a durable SQL-backed implementation of the M12
`DashboardPreferenceStore` contract. It uses the existing `alhambra_data`
`Database` / `DatabaseTransaction` abstraction; it does not introduce another
storage API and does not add storage dependencies to `alhambra_ui`,
`alhambra_plugin_api` or `alhambra_plugin_runtime`.

## Adapter

`SqliteDashboardPreferenceStore` is in
`alhambra_plugin_host` and accepts an injected `Database`, the M12
`DashboardPreferenceCodec`, and an optional revision generator.

Call `initialize()` after the host opens its database. The adapter creates
`alhambra_dashboard_preferences` with a composite primary key over product,
dashboard, tenant, scope type and scope ID. It stores the versioned payload,
schema version and opaque revision separately.

Writes execute in a database transaction:

- A null expected revision uses create-only `INSERT OR IGNORE`.
- A non-null expected revision updates only the row with that exact revision.
- The adapter reads the authoritative row before committing and reports success
  only when its newly generated revision is present.
- Otherwise it returns a conflict with the current snapshot, or null when the
  create-only operation lost to a competing insert.

This prevents silent last-write-wins behavior. A database implementation must
provide real transactional isolation and durable commits. The generic
`InMemoryDatabase` is not evidence of crash durability or cross-process safety.

## Platform and production boundaries

The adapter uses SQLite SQL semantics but injects the existing generic
`Database` contract. The repository's `alhambra_data_sqlite` implementation
is a separate optional backend; its supported platforms and durability must be
validated independently. Do not claim that this adapter makes SharedPreferences,
browser storage, or an in-memory database transactional.

For production, open a file-backed database using a backend appropriate to the
target platform, initialize the table before use, and share the database
connection through the host composition root. Validate restart recovery,
concurrent writers, file locking and migrations on every claimed platform.
If a target backend cannot guarantee the transaction behavior, it must not be
used to claim atomic compare-and-set.

The host still owns authentication, tenant/workspace authorization and scope
construction. A scope value is a partition key, not proof of access. User,
workspace and compiled-profile precedence remains an explicit host policy.

## M12 CI follow-up

The M12 merge had failed format checks in both host workflows. M13 reformats
the preference source/tests and expands the dedicated workflow to format,
analyze and test the complete host package, including the SQL adapter.
The repository-wide package architecture checker also failed its own test in
the M12 run; that unrelated checker failure remains visible and is not masked
or reclassified as a dashboard pass.
