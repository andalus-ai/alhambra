# Finance M1g — local snapshot adapters and runtime wiring

**Status:** Source-reviewed follow-up; not a production persistence approval.  
**Audited revision:** `main` after M1f merge (2026-12-13).  
**Scope:** Eight Finance local snapshot repositories and their Riverpod provider registrations.  
**Safety:** No runtime source, package manifest, stored record, encryption key, schema or migration was changed.

## Finding

M1g closes an important gap left by the M1f model-only review: the journal and ledger JSON models are not merely hypothetical serialization surfaces. The current Finance application wires local snapshot repositories into its default providers. Several additional accounting workflow repositories are wired the same way.

The adapters call `LocalDBService.getPreference` and `LocalDBService.savePreference` with fixed, global storage keys. The imported implementation (`package:kaysir/services/local_database/local_storage_service.dart`) is not part of this repository tree, so its actual backing engine, transaction semantics, encryption implementation, backup/restore behavior and failure guarantees remain **unknown**.

## Source-reviewed snapshot inventory

All eight inspected adapters:
- default their encryption-password argument to the literal `your-secure-password`;
- call `LocalDBService.initialize(encryptionPassword: ...)`;
- serialize a `schemaVersion: 1` field, but their snapshot readers do not validate or dispatch on that version;
- use a fixed storage key, with no tenant or legal-entity parameter in the storage key or store interface;
- persist through preference-shaped get/save calls rather than a demonstrated transactional ledger database.

| Record | Repository / snapshot | Storage key | Snapshot fields | Provider wiring |
|---|---|---|---|---|
| M1G-PERSIST-001 | `LocalJournalApprovalRepository` / `JournalApprovalRepositorySnapshot` | `accounting.journal_approval.snapshot.v1` | `requests` | `journalApprovalRepositoryProvider` constructs it by default; initial seed requests are also supplied. |
| M1G-PERSIST-002 | `LocalPostedLedgerRepository` / `PostedLedgerRepositorySnapshot` | `accounting.posted_ledger.snapshot.v1` | `postings` | `postedLedgerRepositoryProvider` constructs it by default; the accounting notifier hydrates it. |
| M1G-PERSIST-003 | `LocalAccountingPolicyRepository` | `accounting.policy_profile.snapshot.v1` | `profile` | `accountingPolicyRepositoryProvider` constructs it by default. |
| M1G-PERSIST-004 | `LocalBankStatementRepository` / `BankStatementRepositorySnapshot` | `accounting.bank_statement.snapshot.v1` | `lines` | `bankStatementRepositoryProvider` constructs it by default. |
| M1G-PERSIST-005 | `LocalFinancialPeriodCloseRepository` / `FinancialPeriodCloseRepositorySnapshot` | `accounting.financial_period_close.snapshot.v1` | `records`, `auditEvents` | `financialPeriodCloseRepositoryProvider` constructs it by default. |
| M1G-PERSIST-006 | `LocalFinancialReportReleaseArchiveRepository` / `FinancialReportReleaseArchiveRepositorySnapshot` | `accounting.financial_report_release_archive.snapshot.v1` | `recordsByPeriod`, `auditEvents` | `financialReportReleaseArchiveRepositoryProvider` constructs it by default. |
| M1G-PERSIST-007 | `LocalFinancialReportReleaseDistributionRepository` / `FinancialReportReleaseDistributionRepositorySnapshot` | `accounting.financial_report_release_distribution.snapshot.v1` | `resolutionsByPeriod`, `auditEvents` | `financialReportReleaseDistributionRepositoryProvider` constructs it by default. |
| M1G-PERSIST-008 | `LocalFinancialReportReleaseSignOffRepository` / `FinancialReportReleaseSignOffRepositorySnapshot` | `accounting.financial_report_release_signoffs.snapshot.v1` | `resolutionsByPeriod`, `auditEvents` | `financialReportReleaseSignOffRepositoryProvider` constructs it by default. |

### Exact source identities

The following blob identities were read from the current default branch:

| Source | Blob SHA |
|---|---|
| `local_journal_approval_repository.dart` | `03e0ecb8ad6ce6f4175c82c44d3f38a0d5a8e3af` |
| `local_posted_ledger_repository.dart` | `7fb370e08b83246b47e366ccf52df4f548426ff4` |
| `local_accounting_policy_repository.dart` | `2fa336260e2273590859ed6bcfc313eb0c09ee98` |
| `local_bank_statement_repository.dart` | `1c4f16bc1f0a8575802da2c2ebe951dc49ac06e1` |
| `local_financial_period_close_repository.dart` | `06fe7eb92b45bf840ca89a73c7d6aa1098b97264` |
| `local_financial_report_release_archive_repository.dart` | `a0a53fe4a7e14ba318973a5399e2115aa3a69970` |
| `local_financial_report_release_distribution_repository.dart` | `1997bc213b9bb7b52d229ed77fc74d5f6953d5ea` |
| `local_financial_report_release_signoff_repository.dart` | `8353c654d6ecfcde34f996a56566d1a872226981` |

## Material correctness and security risks

### 1. Fixed global preference keys are not tenant isolation

The snapshot store interfaces accept only a snapshot and use one fixed key. No tenant/company identity is supplied to the store or included in the key. This is insufficient evidence of tenant isolation for multi-tenant accounting. Model-level scope, if any, does not replace storage-level access control and partitioning.

### 2. The default encryption password is a hard-coded placeholder

Every inspected local snapshot adapter defaults `encryptionPassword` to `your-secure-password` and passes it to the external `LocalDBService.initialize`. The external service implementation is unavailable in this repository, so the actual encryption behavior cannot be asserted. The fixed default is nevertheless unsafe as a production key-management contract.

Do not simply change the default or rotate keys in place: existing local data may become unreadable. A future remediation must use host-managed secret/key injection and a tested, backward-compatible re-key migration with backup/restore verification.

### 3. Hydration and persistence failures can be mistaken for empty/default state

The repository hydration paths catch storage and deserialization exceptions and return without exposing a typed failure to callers. Some store implementations additionally catch initialization/read/write failures and return `null` or silently return from `write`. This can make corrupted, unsupported or inaccessible stored data look like a missing snapshot or default state.

Mutations also enqueue writes with `unawaited(_queuePersist())`. The state notifier can update UI state before a durable write has completed; the observed notifier path does not await a committed persistence receipt. A failed write therefore must not be presented as a successful durable financial operation.

### 4. A schema version is written but not enforced

The snapshot writers emit `schemaVersion: 1`, while the inspected readers parse payload fields without validating the version. A version marker that is ignored does not provide compatibility or migration safety. Unsupported versions and malformed records need explicit rejection/quarantine and observable recovery paths.

### 5. The posted ledger exposes a destructive clear path

`LocalPostedLedgerRepository.clear()` clears the in-memory postings and queues an empty snapshot write. `PostedLedgerNotifier.clear()` exposes that operation through the application provider. This conflicts with the required append-only history invariant for posted accounting records.

The call sites and intended product semantics still need a complete consumer review, but this path must not be used to erase authoritative posted history. Corrections should use reversal/adjustment entries. Any demo/reset behavior must be isolated from the authoritative ledger.

## What this evidence does and does not prove

**Proven from inspected source:**
- Eight local snapshot adapters exist and use the listed fixed keys.
- Their default Riverpod providers instantiate these local adapters.
- The adapters call the preference-shaped `LocalDBService` API.
- A hard-coded default password is passed to initialization.
- Snapshot version markers are written without reader-side version dispatch.
- The posted-ledger provider exposes a clear operation.

**Not yet proven:**
- The underlying storage engine and its atomicity/durability guarantees.
- Whether the external service encrypts data, how keys are derived/stored, or which platforms share the same store.
- Whether backups, restore, device transfer or export include these preference keys.
- Whether snapshots are partitioned by tenant/company elsewhere in the host.
- Production reachability, all call sites, external consumers and historical deployed payloads.
- Whether other Finance source files contain additional persistence adapters; the CI candidate artifact is still unavailable.

## Required remediation gates

1. Retrieve and disposition the merged M1e `finance-persistence-candidates.json` artifact; continue repository-wide source and host-adapter tracing.
2. Inspect the external `LocalDBService` implementation and every platform-specific backend before making durability or encryption claims.
3. Replace the fixed default password with host-managed secret/key injection only through an explicit compatibility/re-key plan.
4. Introduce tenant/legal-entity scoped storage contracts and authorization checks before treating these stores as multi-tenant financial persistence.
5. Make hydration return an observable typed result; fail closed on storage, corruption and unsupported-version errors. Do not map failure to an empty ledger.
6. Make authoritative writes awaited and return a durable commit receipt; add failure-injection and restart/recovery tests.
7. Remove destructive clearing from the authoritative posted-ledger API. Keep any demo reset in a separate non-production repository.
8. Add historical snapshot fixtures for all eight formats and verify backup/restore, schema upgrade, rollback and tenant isolation.
9. Reconcile ledger history by tenant/company, currency, row count, debit/credit totals and reversal lineage before any migration or cutover.

## Decision

M1g adds verified evidence that several Finance preference snapshots are active default application adapters, including the posted-ledger snapshot. This changes their status from merely possible serializers to **source-confirmed local persistence paths**. It does not establish production-grade durability, security, tenant isolation or a safe migration path.

Keep all runtime source and stored data unchanged. Do not delete, rotate, migrate or repurpose these keys until the external storage implementation, deployed payloads, consumers and recovery plan have been verified.

## Related documents

- [Finance capability architecture](README.md)
- [M1f persistence inventory](M1F_PERSISTENCE_INVENTORY.md)
- [M1e persistence and serialization evidence](M1E_PERSISTENCE_AND_SERIALIZATION_EVIDENCE.md)
- [M1d ownership and migration disposition](M1D_OWNERSHIP_AND_MIGRATION_DISPOSITION.md)
- [M2-A Money contract](../../FINANCE_MONEY_CONTRACT_M2A.md)
