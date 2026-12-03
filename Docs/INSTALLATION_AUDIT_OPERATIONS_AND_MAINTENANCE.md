# Installation Audit Operations and Maintenance

This document defines operational inspection and maintenance for the durable
plugin-installation audit journal. It complements the retention, archive
catalog, and verified restoration contracts in
[installation crash-recovery conformance](INSTALLATION_CRASH_RECOVERY_CONFORMANCE.md).

## Ownership boundaries

Alhambra provides optional adapter capabilities for:

- read-only health snapshots of the local SQLite journal;
- bounded counts and storage-footprint measurements;
- explicit passive WAL checkpointing with a reported outcome.

The host remains responsible for:

- scheduling and authorization of maintenance;
- external archive-object availability, authenticity and lifecycle checks;
- alert routing, dashboards, SLOs and tenant/workspace scoping;
- coordinated backups and isolated restore drills;
- VACUUM, destructive compaction, filesystem capacity management and
  maintenance windows.

The SQLite operations adapter is a separate connection to the journal
database. It does not alter installation projections, prune audit events,
restore archives, or claim that an external archive object is available.

## Health inspection

`PluginInstallAuditStorageHealthProvider.inspectHealth` returns a point-in-time
snapshot containing:

- schema version and SQLite journal mode;
- current operation, append-only event, unresolved operation and archive counts;
- restored archive count;
- database and WAL file sizes when available;
- state, warnings and an optional inspection error.

Null measurements mean unsupported or unavailable, not zero. The snapshot is
observational: it does not reserve disk capacity, verify external object
storage, or guarantee that a subsequent write will succeed. A schema older
than v6 or a file-backed database not using WAL is reported as degraded by the
SQLite adapter. A failed schema inspection is reported as unavailable.

The snapshot deliberately does not infer archive-object health from the local
catalog. Hosts should compare each local manifest against the external archive
system and verify the archive receipt/payload using the configured archive
adapter.

## Explicit WAL maintenance

The SQLite adapter supports only an explicit `PRAGMA wal_checkpoint(PASSIVE)`
request. Passive checkpointing makes progress without waiting for readers or
writers to release their locks. The result reports the WAL frame count,
checkpointed frame count, completion status and observed file sizes. An
incomplete checkpoint is a partial result, not a reason to force a blocking
checkpoint automatically.

The adapter does not run `FULL`, `RESTART` or `TRUNCATE` checkpoints, nor
`VACUUM`. Hosts can schedule stronger maintenance only when their deployment
has an explicit maintenance window and an appropriate backup/restore plan.
Do not automatically chain a passive checkpoint into a blocking checkpoint
or compaction operation.

A passive checkpoint may run while normal journal operations are active.
SQLite arbitrates the database-level work; if readers or writers prevent full
progress, the result reports that condition. The host may retry later. This is
not a distributed lock and does not coordinate unrelated archive object-store
operations.

## Restore and retention coordination

The local SQLite journal is the serialization authority for its own rows.
Archive verification and retrieval happen outside the SQLite transaction and
must use immutable archive objects. The final prune or restore is then
validated and committed in a local SQLite transaction.

- Do not mutate or replace an archive object after its receipt is issued.
- Keep the external archive object until the local restore ledger confirms a
  successful restore and any required retention/backup policy permits deletion.
- A prune retry after successful pruning must not delete anything again.
- A restore retry after a committed restore is rejected by the restore ledger;
  inspect the local manifest and restore ledger rather than replaying effects.
- If prune and restore race, one local transaction wins. The losing operation
  must re-read the catalog and current audit state, then follow the normal
  idempotency rules. Never bypass a failed CAS/uniqueness check.
- Do not hold a SQLite transaction open while downloading an archive or
  contacting remote object storage.

This coordination protects local SQLite state only. It does not create a
cross-store transaction with S3-compatible storage, a backup service, or an
external catalog.

## Backup and disaster-recovery runbook

For a consistent recovery point, coordinate backups of:

1. the installation journal and its WAL state;
2. the installed-plugin record store;
3. filesystem/package state needed to operate installed plugins;
4. archive object references and the external archive objects themselves;
5. host configuration, encryption keys and signing-key references required by
   the archive adapter.

Use SQLite's online backup facilities or a coordinated checkpoint/backup
procedure. Never copy only the main database file while a live WAL may contain
committed pages. Restore into an isolated location first and run schema
migration checks, audit query checks, archive catalog checks, restore-ledger
checks, fencing checks and installed-record consistency checks before
production cutover.

Archive audit restoration restores safe transition history only. It does not
rewind the current operation projection, installed-plugin records, approval
identity ledger or fencing state. A complete disaster recovery therefore
requires coordinated restoration of the operational stores and filesystem,
not just the audit archive.

## Operational signals

Hosts should emit metrics and alerts for at least:

- inspection state and inspection failures;
- unresolved operation count and age of oldest unresolved operation;
- archive count, oldest archive age and catalog-to-object mismatches;
- archive verification failures and receipt/digest mismatches;
- restore attempts, failures, already-restored outcomes and duration;
- retention backlog and prune failures;
- database/WAL bytes, free disk capacity and checkpoint completion ratio;
- backup age and most recent successful isolated restore drill.

Do not treat a missing measurement as zero. Keep high-cardinality identifiers
(operation IDs, archive IDs and plugin IDs) in structured logs or traces rather
than metric labels. Never emit archive payloads, signing keys, credentials,
filesystem paths or package contents in operational metrics.

## Conformance requirements

An adapter claiming the health capability must:

- report unavailable rather than fabricated zero values when inspection fails;
- distinguish null/unsupported measurements from zero;
- avoid mutating journal state during inspection;
- report schema and journal mode where supported.

An adapter claiming the maintenance capability must:

- perform only the explicitly requested maintenance action;
- report partial/incomplete checkpoint outcomes without silently escalating;
- report start/completion times and available frame/size measurements;
- leave retention, archive deletion, VACUUM and blocking maintenance to the host.

The SQLite adapter tests cover health counts, unresolved-operation counts,
WAL-mode reporting, passive checkpoint outcomes and unsupported in-memory
checkpoint behavior.
