# Project snapshot migration safety M2.12

## Outcome

This milestone adds a reusable, non-destructive migration primitive and a
complete registry of the four legacy Project Management snapshot streams:

- `project.created_portfolio.snapshot.v1`
- `project.portfolio_view.snapshot.v1`
- `project.delivery_command_view.snapshot.v1`
- `project.status_update_preferences.snapshot.v1`

The scoped context creates one host callback-backed store per key using the
same normalized tenant/workspace/principal scope.

## Migration protocol

For each key independently:

1. Read the legacy snapshot through a host-owned read-only source adapter.
2. If the source is absent, report `sourceMissing` without writing.
3. Read the scoped target. If it already matches, report
   `alreadyPresent`; if it differs, report `targetConflict` and do not
   overwrite it.
4. If no target exists, write the source snapshot and read it back.
5. Report `copiedAndVerified` only when the read-back is structurally equal
   to the source. A failed read-back throws and requires operator recovery.

Map key order is ignored; nested map/list contents and scalar values must match.
The migration API has no source-delete operation. The original LocalDB value
must remain available until a separate, explicitly approved retirement
milestone.

## Host responsibilities and limitations

- Build the legacy source adapter using the exact legacy LocalDB initialization,
  encryption password and backend that wrote the deployed data.
- Derive the target scope from the authenticated host session; never from UI
  input. Authorize legacy reads and target writes independently.
- Serialize migration for each target scope/key. This helper is retry-safe for
  sequential execution but does not provide distributed locking or compare-and-
  swap; concurrent migration workers must be coordinated by the host.
- Do not run migration across accounts/tenants without an explicit ownership
  mapping. The legacy keys are global/unscoped, so the host must establish
  which authenticated scope owns the old local data before copying it.
- Preserve backups and surface corruption, decode failures and target conflicts.
  Do not convert malformed snapshots to empty preferences during migration.
- This milestone does not wire the scoped stores into legacy Riverpod providers,
  remove LocalDB adapters, or claim the old screens are multi-tenant-safe.
  Provider composition must follow after host identity ownership and LocalDB
  source semantics are verified.

## Validation

Tests cover successful copy/read-back, identical retry, target conflict,
missing source, failed verification and the four-key context. They are added
but were not executed in this GitHub-only workflow. No analyzer, formatter or
Flutter CI success is claimed.
