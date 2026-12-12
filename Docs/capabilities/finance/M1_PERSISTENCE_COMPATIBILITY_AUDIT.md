# Finance M1c — Persistence and Compatibility Audit

## Purpose

Identify Finance data contracts that must remain readable before legacy packages or source files are moved, consolidated, or retired.

This audit complements the repository-wide source dependency graph. The scanner records lexical persistence markers in its `registrations` section under the `persistence` category. The generated graph remains the evidence source; this document defines how to review it.

## Scanner evidence

The current marker set includes:

- JSON serialization: `toJson`, `fromJson`, `jsonEncode`, `jsonDecode`, `JsonSerializable`, `JsonKey`.
- Hive-style persistence: `TypeAdapter`, `HiveType`, `HiveField`, `Hive.box`.
- Local key/value and file storage: `SharedPreferences`, `writeAsString`, `readAsString`.
- SQL and schema lifecycle: `openDatabase`, `sqflite`, `DriftDatabase`, `DriftAccessor`, `schemaVersion`, `MigrationStrategy`.
- Object stores and secure storage: `Isar`, `IsarCollection`, `ObjectBox`, `SecureStorage`, `FlutterSecureStorage`.

These are candidate markers, not a complete storage inventory. Add new markers only with a focused fixture and a clear explanation of what they detect.

## Required manual review

For every Finance package and legacy source family, inspect:

1. **Serialized payloads** — field names, required/optional fields, nullability, default values, date/time formats, decimal representation, currency codes, and enum wire values.
2. **Database contracts** — table/collection names, primary keys, indexes, constraints, schema versions, migration ordering, and downgrade/restore behavior.
3. **Local storage keys** — exact key strings, key prefixes, tenant/company scoping, encryption boundaries, and cache invalidation.
4. **Generated artifacts** — generated serializers, adapters, schema snapshots, build-runner configuration, and checked-in generated code.
5. **Historical data** — fixtures, exports, backups, importers, and any Syirkah/accounting records whose meaning depends on historical policy.
6. **External consumers** — data written or read by other apps, integrations, exports, reports, or older released versions.

## Compatibility disposition

Record one disposition per persisted contract:

| Disposition | Meaning |
|---|---|
| Keep | Current owner remains authoritative; no migration required. |
| Share | Contract moves to a shared capability with a compatibility adapter. |
| Migrate | A versioned migration and rollback/restore strategy are required. |
| Freeze | Legacy format remains readable but is no longer written. |
| Retire | Only after evidence proves no supported reader, writer, backup, or external consumer remains. |

Every migration must define source and target versions, deterministic transformation, idempotency, failure handling, observability, and backup/restore verification. Finance amounts must not be converted through binary floating-point as a migration shortcut.

## Evidence gaps and stop conditions

- The scanner is regex-based and may report comments/string literals as false positives.
- Dynamic storage keys, reflection, generated code, native plugins, remote databases and downstream repositories may not be discovered.
- A missing marker is not evidence that a package has no persisted data.
- No source deletion, package rename, key change, schema rewrite, or wire-format change is approved by this audit alone.

M1c is complete only when each candidate has an owner, concrete storage location, compatibility policy, and reviewed consumer/backup evidence. Unknowns remain explicit blockers rather than being treated as unused.
