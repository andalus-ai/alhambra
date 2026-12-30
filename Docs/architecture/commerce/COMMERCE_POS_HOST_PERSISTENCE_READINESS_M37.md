# Commerce POS host persistence integration readiness M37

## Purpose

M37 rechecks the concrete POS persistence integration against the current
repository tree after the storage-port, Sembast adapter and bootstrap evidence
milestones. It defines what the owning host must supply before any adapter can
be selected for production offline sales.

## Verified repository state

### Package and dependency boundary

- `alhambra_commerce_pos_domain` owns the outbox model and codec.
- `alhambra_commerce_pos_storage` owns the engine-neutral snapshot-store
  interface. Its package has no Flutter or database-engine dependency.
- `alhambra_commerce_pos_sembast` is an optional adapter package. It accepts
  a caller-owned Sembast `Database` handle; it does not open a path or own
  database lifecycle.
- `alhambra_app` directly depends on the POS domain and storage-port packages,
  but does not directly depend on `alhambra_commerce_pos_sembast`.
- The app manifest contains ObjectBox and Hive dependencies, but the inspected
  POS composition does not provide a verified host adapter using either
  engine. Dependency presence is not adapter evidence.
- The source-only `modules/commerce/point_of_sales/` tree remains a legacy
  application module rather than a standalone package. Its package extraction
  must continue as vertical slices, not a wholesale move of UI and global
  provider dependencies.

### Sembast adapter evidence

The optional adapter writes one JSON-compatible snapshot to one Sembast record
inside a Sembast transaction. Its package tests use a file-backed VM database
and cover:

- complete snapshot write/read and codec round-trip;
- close/reopen of the file database;
- preservation of the last committed record when JSON encoding fails;
- overlapping writes without a partial snapshot;
- retention of unsupported schema data for recovery inspection.

These are useful adapter-level tests. They do not prove Android/iOS plugin or
filesystem behavior, process-kill recovery, cross-process coordination,
authenticated encryption, backup consistency or restore recovery. The
adapter explicitly stores plaintext and is not approved for production sales
or customer data.

### Legacy database and key lifecycle

The M13 audit remains current: the LocalDB implementation and its declared
dependency/source are absent from the standalone host package graph. The
repository therefore does not establish its database format, encryption/KDF,
key-sharing scope, migration API, backup format or rollback behavior.

The secure-store key resolver protects key material only. It does not encrypt
Sembast, SQLite, ObjectBox or other database files. No existing database may
be re-keyed, cleared or replaced based on a missing snapshot or missing secure
store value.

## M37 decision

No production backend is selected and no host wiring is added.

- Keep the engine-neutral POS storage port independent from Flutter and
  concrete database engines.
- Keep Sembast optional and host-owned; do not add it to the default app
  dependency graph merely because the package exists.
- Do not substitute ObjectBox, Hive or generic LocalStore CRUD without a
  specific adapter design and verified transaction/lifecycle semantics.
- Keep missing storage and key configuration fail-closed.
- Keep encryption/key provisioning and legacy migration disabled until the
  owning host supplies the source/version and verified migration contract.
- A snapshot's absence is not proof that the whole store is new. Bootstrap
  still requires the complete M34 evidence inventory and M35 reservation
  boundary under one independently verified atomic coordination domain.

## Required host integration contract

Before production activation, the owning host must provide and verify all of
the following:

1. **Ownership:** one documented owner for the POS database path, open/close
   lifecycle, application background/foreground behavior and disposal.
2. **Dependency closure:** a standalone host/package manifest and lockfile
   that declare the concrete adapter and all direct dependencies without
   importing undeclared application services.
3. **Durable storage:** file-backed write/read tests using the exact production
   engine and schema; failed writes preserve the last committed snapshot.
4. **Concurrency:** serialization or revision fencing across every writer
   that can access the same store, including multiple isolates/processes where
   supported. Process-local notifier serialization alone is insufficient.
5. **Recovery:** app restart and forced process termination around writes,
   hydration, checkout and synchronization; queued offline sales and
   idempotency keys must survive.
6. **Corruption:** malformed, truncated, unsupported-version and
   authentication-failed records remain recoverable; never map them to an
   empty outbox or overwrite them during startup.
7. **Tenant/store scope:** physical or cryptographically enforced separation
   for tenant/store data, with tests for cross-scope reads and writes.
8. **Encryption:** approved authenticated encryption at rest, key derivation
   and platform key storage with documented rotation/recovery. SecureStore
   lookup alone is not encryption.
9. **Backup/restore:** consistent backup while writers are quiesced, integrity
   verification, restore/read-back, and recovery after interrupted restore.
10. **Bootstrap atomicity:** database, outbox, manifest, journal, legacy
    persistence, restore provenance and prior key/store metadata are inspected
    and reserved under one verified exclusive lock or serializable transaction.
11. **Platform evidence:** Android and iOS integration runs on supported
    device/emulator targets, plus desktop VM where supported; record exact
    SDK, OS and engine versions.
12. **Operational observability:** persistence failures and recovery-required
    states are surfaced to the host/operator without logging payloads, secrets
    or sensitive customer data.

## Acceptance matrix

| Area | Current evidence | Production status |
| --- | --- | --- |
| Pure-Dart storage port | Present; engine-neutral | Accepted as contract only |
| Sembast file-backed VM behavior | Package tests cover reopen, failure preservation and schema retention | Adapter spike only |
| Host database lifecycle | Adapter receives caller-owned handle; app integration absent | Blocked |
| Android/iOS persistence | No POS adapter device evidence in this package | Blocked |
| Encryption at rest | Sembast adapter is plaintext; key resolver is not encryption | Blocked |
| Legacy LocalDB migration | Implementation/version/API absent | Blocked |
| Cross-process coordination | Not established by notifier or adapter tests | Blocked |
| Whole-store bootstrap atomicity | No shared coordinator across all evidence sources | Blocked |
| Backup/restore recovery | No POS-specific verified host contract | Blocked |

## Next implementation sequence

1. Obtain the owning host's actual LocalDB source/version and supported
   lifecycle, locking, encryption and migration APIs—or an explicit decision
   to migrate to a new engine with a verified non-destructive import path.
2. Choose one host-owned persistence implementation based on those facts.
3. Implement the adapter against the current storage port and the explicit
   presence contract once that contract is merged into the target branch.
4. Add file-backed and Android/iOS integration tests, including restart,
   process-kill, concurrent writers, corruption, tenant isolation and restore.
5. Only after those gates pass, integrate the evidence reader and atomic
   reservation coordinator. Do not treat independent reads followed by a
   journal compare-and-set as atomic new-store proof.

## Validation status

- Inspected the current app manifest, POS storage port, optional Sembast
  adapter, adapter tests, host composition tests, lifecycle tests, bootstrap
  evidence policy and M13/M14/M24 architecture decisions.
- Confirmed the app does not directly depend on the optional Sembast adapter.
- Confirmed the Sembast package tests exercise a file-backed VM database but
  do not establish Android/iOS, encryption, backup/restore or process-kill
  guarantees.
- No database, key, persisted record or host dependency was changed.
- This readiness audit adds documentation only; Dart format, analyzer,
  package tests and mobile integration tests were not run.
