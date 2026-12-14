# Project legacy storage migration readiness M2.15

## Outcome

M2.15 records the verified boundary between the legacy Project snapshot keys and the required host-owned scoped storage introduced in M2.14. It deliberately does not run a migration: the original deployed source backend, decoding configuration and ownership mapping are still not established.

M2.14 is merged (PR #363, merge commit `05b2e6957c0a556d266ebe889d4e9489f4da83fd`). Its provider now fails closed unless the host supplies one authenticated `ProjectPortfolioLegacyStorageContext`. The change removes the unresolved `LocalDBService` implementations; it does not recover or migrate their former data.

## Verified implementation

- `ProjectLegacySnapshotKeys` declares four independent streams:
  - `project.created_portfolio.snapshot.v1`
  - `project.portfolio_view.snapshot.v1`
  - `project.delivery_command_view.snapshot.v1`
  - `project.status_update_preferences.snapshot.v1`
- `ProjectPortfolioLegacyStorageContext` builds four callback-backed stores using the same `ProjectStorageScope` (tenant, workspace, principal).
- `ProjectSnapshotStore` exposes read/write only; the host owns durability, encryption, authorization, transactions and concurrency.
- `ProjectLegacySnapshotSource` is read-only and has no delete operation.
- `ProjectSnapshotMigrator` migrates one key per instance. It treats missing source as a no-op, recognizes an identical target, refuses a different target, writes only when the target is absent and verifies by reading back.
- The helper does not coordinate multiple keys, acquire a distributed lock, perform compare-and-swap, validate ownership, or remove the source. Callers must serialize migration for a target scope/key.

## Host integration findings

The standalone host entry point `alhambra/lib/main.dart` initializes Hive boxes for general Alhambra preferences, sessions and chat history. That is not evidence that these boxes contain the former Project LocalDB values, nor that Hive wrote those values. The Project package's previous `LocalDBService` implementation and its encryption/backend setup are not available as a resolvable dependency in the current Project package.

The inspected standalone host composition creates a general `ProviderContainer` and loads compiled plugin bundles. It does not establish a Project legacy storage context or a verified legacy-source adapter. Other embedding applications may have their own composition roots; they must be audited independently before claiming host integration.

Therefore:
- Do not point the new host callback store at a guessed Hive box or reuse the old key names in a new namespace and call that migration.
- Do not infer that the currently authenticated user owns a formerly global/local snapshot.
- Do not run migration from application startup, plugin activation or a widget/provider initializer.
- Do not treat a repository returning an empty list after decode failure as proof that a source snapshot was empty. Preserve and inspect raw source data before any consumer-level decoding.

## Required evidence before migration implementation

A host migration adapter is blocked until all of the following are recorded:

1. **Source provenance:** exact historical package/version or source commit that implemented `LocalDBService`, the concrete backend, box/table/file location, key namespace and initialization order.
2. **Decode compatibility:** exact serialization shape, encryption algorithm/key derivation and key provenance. Never reproduce embedded legacy passwords or guess keys; recover configuration through an authorized host secret-management path.
3. **Data ownership:** a documented mapping from each legacy device/account installation to the tenant, workspace and principal that owns its records. Ambiguous or shared data requires operator resolution, not automatic assignment.
4. **Backup and access:** a verified read-only source adapter, backup/restore procedure and a way to retain source bytes unchanged.
5. **Target guarantees:** host adapter tests proving scoped partitioning, authorization on every read/write, durable write, read-after-write verification and concurrency control.
6. **Schema validation:** per-key version and shape validation that distinguishes absent, valid-empty, malformed, unsupported-version and partially recoverable data. Malformed data must not be silently normalized to empty.
7. **Operational control:** explicit dry-run, preview, operator approval, progress, retry and conflict reporting. Migration must be resumable without losing the original source.

## Safe migration protocol after the gate is met

- Run under a trusted authenticated host context; derive target scope from the session, never UI input.
- Resolve ownership before reading into a target scope. Stop on ambiguity.
- Acquire a host-level lock or equivalent conditional claim per source identity + target scope + key. The package helper alone is not a concurrency primitive.
- Take/verify a backup and run a dry-run that reports source presence, schema validity, target presence and structural comparison without writing.
- Migrate the four keys independently. Preserve per-key outcomes: missing, copied-and-verified, already-present, conflict, invalid source and failed verification.
- Never overwrite a differing target. Never delete or mutate the source in this milestone.
- Verify target read-back and consumer-level decode before marking a key complete. Persist an audit record without logging snapshot contents or secrets.
- On interruption, resume from recorded per-key outcomes; re-read and re-verify rather than trusting an in-memory completion flag.
- Retire legacy source storage only in a later, separately reviewed milestone after backups, parity, retention and rollback windows are proven.

## M2.15 decision

**Migration remains blocked.** The next implementation milestone is not a speculative LocalDB/Hive adapter. It is host-specific source provenance and ownership discovery. Once a real host supplies that evidence, implement its read-only adapter and a resumable four-key coordinator with concurrency protection, strict schema validation and audit reporting. Keep the generic Project package independent of the concrete backend.

## Validation

This is a source/documentation audit based on the current Project storage contracts and the inspected standalone host entry point/provider composition. No runtime migration was executed. No formatter, analyzer, package test or CI pass is claimed by this documentation-only milestone.
