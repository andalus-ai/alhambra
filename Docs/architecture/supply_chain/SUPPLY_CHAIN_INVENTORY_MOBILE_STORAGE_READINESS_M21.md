# Supply Chain Inventory Mobile Storage Readiness (M21)

## Outcome

M21 updates the M20 persistence decision after inspecting the current
repository. Alhambra now has two optional implementations of the same
`alhambra_data.Database` contract:

- `alhambra_data_sqlite`: pure-Dart `sqlite3` FFI adapter for its documented
  desktop/server targets.
- `alhambra_data_sqflite`: Flutter `sqflite` adapter intended for Android/iOS.

The canonical Supply Chain Inventory domain package remains independent of
both. A future Inventory relational persistence adapter should depend on the
shared `alhambra_data` contract, not on either concrete engine package. The
host selects and injects the implementation for its platform.

This is a repository-backed local-persistence strategy, not a server-authority
or cross-device synchronization solution.

## Repository evidence

### Shared database abstraction

`packages/alhambra_data/lib/src/storage/database.dart` exposes
`Database` and `DatabaseTransaction` with asynchronous query, execute and
transaction callbacks. Both SQLite packages implement this same contract.
Transaction callbacks receive a scoped handle; concrete implementations
invalidate the handle after callback completion.

### Mobile adapter

`packages/alhambra_data_sqflite`:

- depends on Flutter, `sqflite` and `alhambra_data`;
- lets the host own the path, schema version, create/upgrade callbacks,
  tenant partitioning, encryption and backup policy;
- serializes calls through one adapter instance;
- supports explicit independent connections via `singleInstance: false`;
- binds named parameters without interpolating values;
- does not silently fall back to memory/preferences;
- explicitly does not claim Web, encryption-at-rest, backup or cross-device
  synchronization.

Its FFI test suite covers transaction commit/rollback, escaped-handle
rejection, persistence after close/reopen, schema upgrade, concurrent calls
and competing writes through two independent FFI connections. These are
valuable contract tests, but FFI is not native Android/iOS evidence.

### Native integration workflow

`.github/workflows/alhambra-data-sqflite-mobile.yml` defines:
- FFI package formatting, analysis and tests on Flutter 3.50.1;
- Android emulator native integration;
- iOS simulator native integration.

The native integration test checks plugin-backed write, rollback, close/reopen
and committed-data recovery. It does not yet establish physical-device
behavior, abrupt process-kill recovery, multi-process access, backup/restore,
encryption, or Inventory-specific concurrent reservations.

The workflow definition is present. This audit did not find a successful
native run to cite as evidence, so Android/iOS native validation remains
unverified here. Do not infer a pass from the existence of the workflow.

## Architecture decision

1. Keep Inventory domain contracts in
   `alhambra_supply_chain_inventory_domain` and do not add a database driver
   there.
2. Implement one optional Inventory persistence package against
   `alhambra_data.Database` / `DatabaseTransaction`, provided the required
   SQL operations remain supported by both concrete adapters.
3. Keep engine selection in the host composition root:
   - Android/iOS: inject `SqfliteDatabase` from
     `alhambra_data_sqflite`.
   - supported Dart VM/desktop/server local deployment: inject
     `Sqlite3Database` from `alhambra_data_sqlite`.
4. Do not make the Inventory package import Flutter, `sqflite`,
   `sqlite3`, Riverpod or legacy Commerce state.
5. Do not treat local SQLite as a multi-device authoritative stock service.
   When multiple devices can mutate shared stock, the host needs a
   server-authoritative transactional service and conflict/retry semantics.
   Local storage may serve an explicitly designed offline cache/command queue,
   not independently commit global stock truth.
6. Do not add a second engine-neutral SQL abstraction. Reuse
   `alhambra_data.Database` where it is sufficient; document backend-specific
   capabilities when it is not.

## Inventory contract gaps to resolve before persistence implementation

The existing domain package intentionally contains commands and ports, not an
application service. Before implementing a production adapter, the next
milestone must address these gaps:

- `InventoryLotCommandPort` methods accept business commands but do not carry
  an explicit trusted tenant/workspace/principal/warehouse context. A concrete
  adapter must not infer authorization from `warehouseId` or other DTO IDs.
  Introduce a host-resolved trusted context boundary in the application
  service/composition layer, not caller-controlled fields on commands.
- The package does not yet define Inventory-specific audit and outbox event
  contracts. These must be defined before a persistence adapter can claim
  atomic audit/outbox behavior.
- Receipt idempotency needs a canonical payload fingerprint and a unique
  receipt/source-line identity policy. The adapter must distinguish identical
  replay from same-key/different-payload conflict.
- Reservation requires exact decimal allocation reconciliation, row-level
  availability revalidation and a tested concurrency strategy. A local
  SQLite transaction is not automatically equivalent to server isolation.
- Lot status transitions require an explicit legal transition/evidence policy
  in the owning application service. The status enum alone is not that policy.

Do not hide these gaps inside SQL tables or adapter-only conventions.

## Validation evidence and limitations

- Source and package documentation inspected on current `main`.
- FFI test definitions inspected; this audit did not execute them.
- Android/iOS workflow definitions inspected; no successful native run was
  verified during this audit.
- No physical-device, crash-recovery, encryption, backup/restore or
  cross-device synchronization claim is made.
- No Inventory database schema or adapter is added in M21.

## Next milestone

M22 should define the Inventory application boundary required by any storage
engine:

1. Trusted host context and authorization handoff.
2. Canonical idempotency fingerprint/replay outcomes.
3. Inventory audit event contract.
4. Inventory outbox event contract and stable event identity.
5. Receipt lifecycle policy and source receipt identity.
6. Reservation concurrency and atomicity requirements.

Once these contracts are stable, M23 can implement the first transactional
receiving vertical slice using the shared database contract and the selected
host adapter, with FFI and native platform tests kept separate.
