# Finance M1h — storage boundary assessment and migration architecture

**Status:** Source-reviewed architecture decision; implementation deliberately deferred.  
**Audited revision:** `main` after M1g merge (2026-12-13).  
**Scope:** Legacy `LocalDBService` dependency boundary and existing Alhambra data-storage contracts/adapters.  
**Safety:** No Finance runtime source, package manifest, stored record, encryption key, schema or migration changed.

## Executive decision

Do not replace the Finance `LocalDBService` calls with a quick `SharedPreferences`, `LocalStore` or `SecureStore` wrapper. The legacy implementation is not available in this repository and the consuming package does not declare the imported `kaysir` package. Its actual backend and deployed data compatibility are unknown.

Alhambra already provides reusable storage abstractions. Use them as the host infrastructure boundary, but add a Finance-owned persistence contract that expresses accounting requirements: tenant and legal-entity scope, atomic posting, source idempotency, append-only history, immutable audit, outbox, schema compatibility and durable commit receipts. Do not leak generic storage APIs into Finance domain models.

## 1. Verified dependency boundary

### Legacy import and manifest drift

The eight adapters listed in [M1g](M1G_LOCAL_SNAPSHOT_AND_RUNTIME_WIRING.md) import:

```dart
import 'package:kaysir/services/local_database/local_storage_service.dart';
```

The inspected `modules/finance/ky_accounting/pubspec.yaml` declares only Flutter and dev dependencies. It does not declare `kaysir`, `flutter_riverpod`, or the previously identified `uuid` import. The repository tree contains no `kaysir` package or `LocalDBService` implementation, and accessible Andalus repository code search did not return that symbol.

This is a dependency-resolution and reproducibility blocker, not proof that the old service has no deployed users or data. Do not delete the import or change the package manifest based on this bounded inspection alone.

### Existing Alhambra contracts

| Existing contract / adapter | Verified behavior | Finance suitability |
|---|---|---|
| `KeyValueStore` | String key/value read, write, remove. No transaction or scope parameter. | Preferences/configuration only; not an authoritative ledger. |
| `LocalStore` | Generic get/put/delete/contains/clear. No transaction or tenant/legal-entity parameter. | Useful for local caches and non-authoritative snapshots; not sufficient alone for financial posting. |
| `SecureStore` | String secret read/write/remove. Flutter adapter delegates to `flutter_secure_storage`. | Host-managed secret/key material only; not a ledger database or automatic encryption of other stores. |
| `Database` / `DatabaseTransaction` | Query/execute plus a transaction callback. | Closest reusable abstraction for atomic Finance persistence; schema, scope, constraints and migration remain Finance responsibilities. |
| `Sqlite3Database` | Opens SQLite, enables WAL for file databases and foreign keys; transaction uses BEGIN/COMMIT/ROLLBACK. | Potential local relational backend after platform, durability, concurrency and recovery tests. |
| `Sqlite3LocalStore` | JSON key/value table keyed only by `key`. | Not tenant-safe or transactionally coordinated with ledger tables through its public API. |
| `Sqlite3LocalRecordStore` | Composite key includes `org_id`, resource type and resource ID. Null org maps to `_`. | Useful generic record store, but the fallback scope and generic CRUD semantics are not suitable as the sole financial authorization boundary. |
| `SembastLocalStore` / `SembastKeyValueStore` | JSON/string records in Sembast; key/value contract has no tenant parameter. | Possible local application storage, not the default choice for authoritative posting without additional transactional domain schema. |
| `SharedPrefsKeyValueStore` | SharedPreferences string values. | Not appropriate for authoritative financial records. |

Source files inspected:
- `packages/alhambra_data/lib/src/storage/{key_value_store,local_store,secure_store,database}.dart`
- `packages/alhambra_data_prefs/lib/src/shared_prefs_key_value_store.dart`
- `packages/alhambra_data_secure/lib/src/flutter_secure_store.dart`
- `packages/alhambra_data_sqlite/lib/src/{sqlite3_database,sqlite3_local_store,sqlite3_local_record_store}.dart`
- `packages/alhambra_data_sembast/lib/src/{sembast_database_factory,sembast_local_store,sembast_key_value_store}.dart`

## 2. Architecture decision

### Keep the layers separate

1. **Finance domain** defines immutable commands, postings, money, accounting rules and repository ports. It must remain independent of Flutter, Riverpod, SQLite, Sembast, preferences and platform secret APIs.
2. **Finance persistence contract** defines the minimum financial transaction boundary and typed outcomes. It carries trusted tenant/legal-entity context and does not expose raw preference keys.
3. **Alhambra host adapter** injects an opened `Database`, migration runner and host-managed key provider. The Finance capability does not initialize global storage or choose a process-wide password.
4. **Backend adapter** implements the contract using a transactional relational database. SQLite may be used for an explicitly local/offline profile after target-platform verification; server/multi-instance deployments need a server-grade transactional backend.
5. **Legacy bridge** reads the old snapshots in a read-only, bounded migration path. It never becomes a second write authority.

### Required Finance transaction

The durable posting coordinator must commit the following as one database transaction:

- validated journal/posting header and lines;
- trusted tenant and legal-entity scope;
- unique source idempotency identity and request fingerprint;
- open-period/concurrency guard;
- immutable audit record;
- outbox event with stable event identity.

A successful call returns a commit receipt only after the transaction commits. Any failure rolls back all of the above. Publishing the outbox happens after commit and is at-least-once; consumers deduplicate by stable event identity.

### Required scope

Every authoritative row and query must carry non-null `tenant_id` and `legal_entity_id`. Composite uniqueness and foreign keys must include the scope where appropriate. Scope is derived from authenticated host context, never accepted as an untrusted UI-provided filter. Missing or mismatched scope fails closed.

The existing `Sqlite3LocalRecordStore` null-to-`_` convention must not be reused for authoritative Finance records.

### Append-only history

Posted journal and ledger rows must not expose generic update/delete/clear operations. Corrections create linked reversal/adjustment entries. Any local demo reset must use a separate repository and non-production database. Enforce the rule in the Finance persistence API and database permissions/constraints where supported, not only in a screen.

## 3. Encryption and key management

- Never use `your-secure-password`, a source-code constant, a default passphrase or a tenant ID as encryption key material.
- `SecureStore` stores secret material; it does not itself encrypt the SQLite database or provide field-level encryption.
- The plain `sqlite3` adapter inspected here does not establish database-at-rest encryption. Do not claim encrypted SQLite based on WAL, filesystem permissions or use of `SecureStore`.
- Before selecting a backend, define the threat model, supported platforms, key generation, key wrapping, rotation, recovery, device transfer and backup/restore policy.
- Use a vetted authenticated-encryption/database-encryption implementation approved for the target platform. Keep key bytes out of logs, preferences, snapshots and source control.
- Re-keying must be a versioned migration that retains a recoverable backup until data and restore verification succeeds. Never rotate by simply changing the constructor default.

## 4. Snapshot compatibility and migration

The old storage engine and historical deployed payloads are not yet available. Therefore no automatic import or destructive cutover is authorized.

When evidence becomes available, the migration must:

1. Inventory every old key, payload version, platform, tenant/company association, consumer and backup/export path.
2. Preserve each original raw snapshot as immutable migration evidence before transformation.
3. Validate JSON shape and schema version strictly. Unknown versions, malformed records, ambiguous tenant/company scope or invalid monetary precision are quarantined, not defaulted or dropped.
4. Convert records using explicit versioned adapters. Do not infer currency, scale, rounding or ownership.
5. Import with deterministic IDs and an idempotent migration marker inside one transaction per legal-entity migration batch.
6. Reconcile source and destination by tenant, legal entity, currency, record counts, journal balance, posting totals, approval state, period state, audit lineage and outbox identities.
7. Verify backup restore and restart recovery on every supported platform.
8. Keep the legacy data read-only until sign-off; retire it only after consumers, reconciliation and rollback windows are complete.

Avoid permanent dual-write. If a temporary compatibility window is required, designate one source of truth and make reconciliation and rollback explicit.

## 5. Implementation sequence

| Step | Deliverable | Acceptance gate |
|---|---|---|
| M1h.1 | Recover or formally classify the missing `kaysir/LocalDBService` source and its consumers. | Dependency source, deployed key behavior and platform backends evidenced; otherwise record as unresolved legacy data source. |
| M1h.2 | Define Finance-owned persistence ports and typed hydration/commit outcomes. | No generic preference API in domain; explicit scope and append-only semantics. |
| M1h.3 | Design relational schema and migrations over Alhambra `Database` contract. | Tenant/legal-entity constraints, idempotency, audit, outbox and period guard covered. |
| M1h.4 | Implement one transactional backend and test adapter. | Rollback, concurrency, duplicate replay, crash/restart and tenant isolation tests pass. |
| M1h.5 | Implement host-managed key lifecycle and platform-specific protection. | Threat model, key recovery, re-key, backup/restore and platform test evidence. |
| M1h.6 | Build read-only legacy importer and reconciliation report. | Historical fixtures and representative deployed backups reconcile without data loss. |
| M1h.7 | Cut over one capability at a time. | Explicit product/host opt-in, observable errors, rollback window and no legacy write authority. |

## 6. Required tests before production

- A failed ledger insert rolls back posting, lines, idempotency, audit and outbox together.
- Concurrent duplicate source commands produce one committed posting and a stable duplicate result.
- Same source identity with a different request fingerprint is rejected.
- Tenant A cannot read, mutate, export or infer Tenant B's records, even with a forged identifier.
- A missing tenant or legal entity is rejected.
- A closed-period race cannot commit after period close.
- Posted records cannot be updated, deleted or cleared through the authoritative API.
- Unsupported schema versions and malformed JSON surface typed failures and quarantine evidence.
- A failed read never becomes an empty ledger; a failed write never returns a commit receipt.
- Process interruption, restart, backup restore and key loss/recovery are tested on every supported platform.
- Reversal lineage, currency totals, debit/credit balance and audit/outbox identities reconcile after migration.

## 7. Current decision and blockers

**Approved:** use Alhambra data contracts as infrastructure primitives behind Finance-owned ports; use a relational transaction for authoritative posting; keep secret management separate from data persistence.

**Not approved:** direct replacement of `LocalDBService`; use of preferences for ledger authority; use of `Sqlite3LocalStore` as a tenant-safe ledger; a claim that `sqlite3` is encrypted; key rotation; snapshot import/cutover; source deletion.

**Blockers:** unavailable legacy service source and deployed payloads; missing direct dependency declarations in `ky_accounting/pubspec.yaml`; unverified platform/backend behavior; unavailable M1e CI candidate artifact; incomplete repository-wide consumers and backup/restore tracing.

No runtime changes were made in M1h. The next implementation milestone should begin with a source/consumer and manifest repair audit, then add Finance-owned ports and contract tests before any backend wiring.

## Related documents

- [Finance capability guide](README.md)
- [M1g local snapshot and runtime wiring](M1G_LOCAL_SNAPSHOT_AND_RUNTIME_WIRING.md)
- [M1f persistence inventory](M1F_PERSISTENCE_INVENTORY.md)
- [M1e persistence and serialization evidence](M1E_PERSISTENCE_AND_SERIALIZATION_EVIDENCE.md)
- [M1d ownership and migration disposition](M1D_OWNERSHIP_AND_MIGRATION_DISPOSITION.md)
- [M2-A Money contract](../../FINANCE_MONEY_CONTRACT_M2A.md)
