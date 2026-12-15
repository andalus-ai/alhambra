# Supply Chain Inventory Persistence Decision (M20)

## Status

Decision record based on repository inspection on 2026-12-15. This milestone
selects a bounded adapter strategy; it does not claim that a production
Inventory backend or host integration already exists.

## Decision

Do not designate one persistence engine as the universal Supply Chain
Inventory backend.

1. Preserve `packages/alhambra_supply_chain_inventory_domain` as the
   framework- and storage-neutral canonical domain contract.
2. For Dart VM/desktop/server-side local deployments, an Inventory adapter
   may use the existing `alhambra_data.Database` contract with
   `alhambra_data_sqlite` where its documented FFI platform support applies.
3. For Android/iOS local deployments, the same Inventory adapter boundary may
   use `alhambra_data_sqflite`, the optional Flutter adapter backed by native
   `sqflite`. This package is distinct from the FFI adapter and has separate
   native integration acceptance gates. Web still requires a browser-native
   storage decision and is not covered by either SQLite package.
4. Do not use a single-device SQLite database as the authority for
   server-authoritative multi-device stock, reservation, recall or warehouse
   concurrency. That deployment needs a server-side transactional adapter
   with trusted authorization scope and tested concurrent writers.
5. Do not introduce a database dependency into the domain package, the legacy
   Commerce UI, or F&B recipe/production packages.

This is a deliberate deployment-profile boundary, not a commitment to build
multiple backends before a real host requires them.

## Evidence inspected

### Shared SQLite database contract

`packages/alhambra_data_sqlite/lib/src/sqlite3_database.dart` implements the
existing `alhambra_data.Database` contract. It serializes operations on one
connection, starts write transactions with `BEGIN IMMEDIATE`, gives the
callback a scoped transaction handle, invalidates that handle after callback
completion, and disposes a connection whose rollback fails.

The package `pubspec.yaml` depends on `sqlite3` and documents pure-Dart
support for macOS, Linux, Windows and server environments. Its
`AGENTS.md` explicitly says this is not evidence of Android/iOS/Web support
and that an instance-local queue is not a cross-connection/process lock.

### Existing capability adapter

`modules/fnb/ky_kitchen_sqlite` is the closest in-repository transactional
capability example. Its adapter demonstrates:

- SQLite `BEGIN IMMEDIATE` transactions and database uniqueness constraints;
- idempotency claim + domain records + outbox append in one commit;
- optimistic state-version checks and audit append in the same transaction;
- conditional outbox lease acknowledgement/retry using lease tokens;
- schema versioning, WAL configuration and file-backed restart tests;
- host-owned database path, trusted scope, authorization, encryption,
  backup/restore, worker scheduling and broker delivery.

This is a useful implementation pattern, not a drop-in Inventory store. Its
schema, ticket ownership and API must not be copied as a second Inventory
domain.

### Lifecycle persistence

`packages/alhambra_lifecycle_sqlite_store` provides further examples for
transactional migrations, schema version checks, WAL checkpoints, maintenance
audit and separate-connection tests. It is a lifecycle event store, not an
Inventory repository.

### Existing Inventory domain and legacy UI

The canonical Inventory package remains pure Dart and explicitly assigns
persistence, transactions, trusted scope, authorization and outbox to the
host. The M19 audit established that the current legacy Commerce Inventory
providers and callback-based mutation application are in-memory/demo
presentation state and cannot be promoted to the durable source of truth.

## Required transaction boundary

The first concrete adapter must implement one vertical slice only:

**Receive stock -> create receipt and lot -> idempotency record -> audit record
-> outbox event.**

All records must commit or roll back together. The implementation must also
prove:

- tenant/workspace and warehouse scope are resolved from authenticated host
  context and enforced by the persistence query/command boundary;
- receipt/source-line identity is unique within the authorized scope;
- same idempotency key + same canonical payload returns the original result;
- same key + different payload returns a typed conflict;
- expected revisions and lifecycle transitions are enforced in the write
  transaction;
- audit and outbox rows are appended atomically with domain state;
- schema migrations are ordered, transactional and reject newer schemas;
- two independent connections cannot create duplicate receipt/lot outcomes;
- file-backed restart recovers committed data and does not acknowledge
  uncommitted work;
- outbox consumers deduplicate stable event IDs because delivery is
  at-least-once.

The adapter must not accept caller-provided scope IDs as proof of authorization.
The host authenticates and authorizes before invoking the application service;
the adapter still scopes every query and mutation using the trusted context
passed through that service.

## What remains unproven

- No Inventory SQLite adapter currently exists.
- `alhambra_data_sqflite` now exists as an optional Android/iOS adapter, but
  its presence and FFI contract tests alone do not prove native device
  durability or production readiness. See M21 for the current evidence and
  remaining native acceptance gates.
- No server-authoritative Inventory API/database implementation was identified
  and validated for multi-device concurrent stock mutations.
- No host-specific authentication/warehouse authorization integration was
  inspected deeply enough to claim production readiness.
- Existing F&B SQLite code proves a pattern and test approach, not a substitute
  for Inventory-specific receipt, lot, reservation and recall invariants.

## Implementation gates

Before coding the first adapter, choose the actual host and deployment
profile. Then:

1. Inspect its database ownership, migration lifecycle, backup and encryption
   requirements, trusted principal/tenant context and warehouse policy.
2. Confirm whether writes are local-first or server-authoritative and whether
   multiple devices/processes can mutate the same stock.
3. Select only a backend whose transaction/isolation semantics match that
   concurrency model.
4. Define Inventory-specific schema and repository/application service
   contracts; do not copy Kitchen tables or reuse a generic transaction
   abstraction that hides required isolation semantics.
5. Implement receipt + lot + idempotency + audit + outbox as one vertical
   slice, with file-backed and independent-connection integration tests for a
   local SQLite profile or real server integration tests for a remote profile.
6. Reuse `alhambra_data_sqflite` for Android/iOS only after its Android and iOS
   native integration lanes pass and host-specific migration, restart,
   competing-writer and lifecycle tests are recorded.
7. Add compatibility read projections for legacy Commerce screens; never
   dual-write the legacy in-memory providers and canonical Inventory store.

## M20 outcome

M20 identifies reusable transaction patterns and sets explicit platform and
deployment boundaries. M21 supersedes the mobile-adapter availability note:
`alhambra_data_sqflite` is now present on main, but its native evidence remains
a separate acceptance gate. M20 intentionally adds no database schema, fake
repository, generic unit-of-work layer, or second stock ledger.
