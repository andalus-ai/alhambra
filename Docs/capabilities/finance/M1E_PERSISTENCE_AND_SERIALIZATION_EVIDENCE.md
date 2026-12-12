# Finance M1e — persistence and serialization evidence

**Status:** Scanner extension and CI artifact proposal; runtime persistence inventory remains manual.  
**Scope:** Dart source markers in Finance-owned source/package paths.  
**Safety:** No persisted format, schema, database, key, runtime adapter or financial record is changed by this milestone.

## Goal

Extend the existing repository-wide Dart source dependency graph with lexical evidence for persistence and serialization. Produce a Finance-focused candidate index that helps reviewers find source files requiring compatibility inspection before consolidation.

This is a discovery aid, not a database introspector, runtime call graph, schema inventory or proof that a detected adapter is active.

## Detected marker families

| Family | Representative markers | Review question |
|---|---|---|
| JSON serialization | `toJson`, `fromJson`, `jsonEncode`, `jsonDecode`, `JsonSerializable`, `JsonKey` | Which fields, enum names, defaults, IDs and nullability are persisted or exchanged? |
| Hive | `TypeAdapter`, `HiveType`, `HiveField`, `Hive.box` | Are type IDs/field indexes stable? Are adapters generated and registered? |
| Preferences and secure storage | `SharedPreferences`, `FlutterSecureStorage`, `SecureStorage` | Which keys, encryption/key lifecycle, tenant scope, backup and re-key behavior exist? |
| SQL / Drift | `openDatabase`, `sqflite`, `DriftDatabase`, `DriftAccessor`, `MigrationStrategy`, `schemaVersion`, `onUpgrade`, `onCreate` | Which schema versions, migrations, transactions, constraints and indexes exist? |
| Object stores | `IsarCollection`, `Isar.open`, `ObjectBox` | Which collection/type IDs, generated schemas and migration rules are in use? |
| File-backed state | `File(`, `Directory(`, `writeAsString`, `readAsString` | Which paths, encodings, backup/export formats and atomic-write guarantees apply? |

Markers are intentionally conservative and lexical. The candidate list may contain comments, examples, tests and unused code. It can miss aliases, wrappers, generated/native code, dynamic keys, remote persistence and storage accessed through application services.

## CI evidence outputs

The existing Finance dependency-audit workflow is extended to:

1. Run the existing architecture scanner unit-test suite, including a regression test for serialization/storage markers and source-line evidence.
2. Generate the normal repository-wide source graph, now including persistence markers in registration records.
3. Generate `finance-persistence-candidates.json` for Finance module files and Finance nested-package-owned files.
4. Retain the candidate artifact with the existing Finance dependency-audit artifact.

The JSON candidate record contains the path, inferred owner, marker names and line-numbered occurrences. The artifact includes explicit limitations. A candidate hit is not proof of runtime use; no hit is not proof of absence.

## Manual compatibility inventory required

For every Finance candidate and every known persistence adapter, record:

- Exact file path, commit/blob identity and artifact kind.
- Storage engine, database/table/collection/bucket/key/path and owning tenant/company.
- Serializer/model/type adapter, generated source and stable field/type identifiers.
- Schema/version history, migration entry points, transaction boundaries and rollback behavior.
- Enum values, default/null behavior, date/time zones, numeric precision, currency and identifier formats.
- Backup, restore, import/export and offline synchronization formats.
- Tests and representative legacy fixtures, including malformed/unknown-version records.
- External consumers and old application versions that may read or write the same data.
- Proposed keep/migrate/forward/freeze/retire disposition, owner and rollback plan.

A code marker alone does not reveal database DDL, remote service schemas, native platform stores, keys assembled dynamically or external systems. Inspect those through their owning adapters, migrations, configuration, integration tests and deployment documentation.

## Financial history invariants

Before changing an authoritative financial record or its persisted representation:

- Preserve tenant and legal-entity/company scope, source identity, currency, exact amount, effective/posted timestamps, journal lines, posting state, reversal relationships and audit provenance.
- Use exact decimal/minor-unit values; never convert historical amounts through binary floating point as a migration shortcut.
- Keep posted history append-only. Correct posted facts with reversal/adjustment entries rather than rewriting or deleting history.
- Define version-aware readers and deterministic, idempotent, restart-safe migrations.
- Unknown enum values or unsupported schema versions must not silently become a valid debit/credit, posted status or empty ledger.
- Validate opening/closing balances, debit/credit totals, currency totals, row counts and source-to-ledger reconciliation before and after migration.
- Require verified backups, restore rehearsal, quarantine/recovery handling and explicit rollback criteria.
- Prove old/new application coexistence behavior before rollout where multiple versions can access the same store.

## Next gate

M1e provides a candidate index only. M1f must turn the artifact and manual source inspection into a reviewed per-file persistence inventory with concrete schema/key/fixture evidence. Only then should M2 introduce canonical exact-money and versioned accounting contracts. No data migration or source retirement is authorized by M1e.

## Related documents

- [Finance capability architecture](README.md)
- [M1 source and consumer audit](M1_SOURCE_AND_CONSUMER_AUDIT.md)
- [M1d ownership and migration disposition](M1D_OWNERSHIP_AND_MIGRATION_DISPOSITION.md)
- [M0 inventory and consolidation baseline](../../FINANCE_MODULE_CONSOLIDATION_M0.md)
