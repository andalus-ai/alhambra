# Project SQLite query adapter M2.24

## Outcome

Adds `modules/project/ky_project_sqlite`, an optional implementation of the
existing `ProjectPortfolioReadPort` using the shared `alhambra_data.Database`
contract. It can run on the existing Dart SQLite or Flutter sqflite adapters
without making either concrete engine a transitive dependency of Project
Management or the plugin runtime.

## Data boundary

The adapter owns only its Project portfolio table and index:

- `tenant_id`
- `workspace_id`
- `project_id`
- `payload_json`

The primary key is the composite
`(tenant_id, workspace_id, project_id)`. Portfolio and single-record reads
include both tenant and workspace predicates in SQL. Returned scope is read
from the selected persisted columns, never copied from the request.

The payload stores the immutable portfolio projection (summary, dates,
progress, health, milestones, risks, team, timeline task references and custom
attributes). The project ID is sourced from the indexed SQL column. Scope
columns are not duplicated inside JSON.

## Host responsibilities

The host opens and closes the database, selects the file/engine, applies
connection security, owns database-global schema migrations and backup/restore,
and composes the adapter with `AuthorizedProjectPortfolioReadPort`. The host
must authorize every read and every call to the low-level write helpers.
`saveRecord` and `deleteProject` are persistence primitives, not domain
commands; do not bypass Project validation, audit or outbox when using them.

The adapter does not provide database row-level security. Local SQLite file
access is outside the isolation guarantee. Tenant/workspace predicates protect
application-level query paths, not a malicious process with direct file access.

## Validation

The package tests use `Sqlite3Database.memory()` and cover tenant and workspace
isolation, same project IDs in separate scopes, nested projection round-trip,
scope mismatch rejection, missing records, malformed JSON rejection and
scope-bound deletion. These tests validate the adapter against the shared
SQLite implementation; mobile sqflite durability still requires platform
integration tests on Android/iOS.

## Non-goals

No canonical Project command model, pagination/cursors, encryption, remote
sync, database-global migration framework, RLS, legacy LocalDB migration or
plugin activation is added. The adapter remains opt-in; hosts with remote
persistence should implement the same read port instead.
