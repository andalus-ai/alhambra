# ky_project_management

Project portfolio, governance and management capabilities for Alhambra.

## Public API

Import `package:ky_project_management/ky_project_management.dart` for:

- Canonical Project Core identifiers, references, status and date ranges.
- Project custom attribute definitions, normalization and value parsing.
- Project domain-pack templates and risk-rule definitions.
- Project finance planning/ledger record types.
- Project form focus/query contract.
- Host-composed portfolio read records, ports, atomic context and providers.

The barrel deliberately does not export legacy screens, route registration,
demo repositories, or app-global providers.

## Ownership

This package owns project lifecycle, portfolio and governance workflows.
Finance posting and accounting remain owned by the Finance capability; project
finance records are workflow/planning projections, not a ledger of record.
Schedule and board interaction remain owned by Gantt and Scrumboard.

## Migration boundary

Existing screens, services and repositories remain in their original
locations. They are not all yet suitable as stable plugin APIs: some depend on
application routing, demo data, Flutter presentation types or neighboring
feature packages. New cross-plugin integrations must use core identifiers and
host-injected ports rather than those implementation details.

## Host-owned persistence

Project Management uses `ProjectSnapshotStore` rather than an
application-specific database package. The host supplies a
`CallbackProjectSnapshotStore` with an explicit tenant, workspace and
principal scope. This scope partitions storage; it is not an authorization
grant. The host remains responsible for authorization, encryption, durability,
concurrency and transaction guarantees.

## Host portfolio reads

Use `ProjectPortfolioReadPort` and `ProjectPortfolioRecord` for host-composed
portfolio queries. Override `projectPortfolioReadContextProvider` through
`ProjectPortfolioReadHostScope`, pairing the authorized adapter with trusted
tenant/workspace/principal scope from the same authenticated session.

Change the opaque `sessionRevision` whenever principal, tenant or workspace
changes. This replaces the nested provider container so old cached records and
in-flight provider state cannot be reused by the new context. The revision is
not an identity or permission. The adapter must authorize every query.

The granular port/scope providers remain as a compatibility bridge. Defaults
fail closed and do not fall back to demo data. The legacy synchronous
portfolio provider and screens still use demo/local records and have not yet
been migrated; do not treat this transitional UI path as production host data.

## Development

Run package checks from this directory with `flutter test` and
`flutter analyze`. The package is currently repository-local and is not
published to pub.dev.

## Legacy snapshot migration

The four known legacy snapshot keys and their scoped callback stores are
available through `ProjectPortfolioLegacyStorageContext`. A host may migrate
one key at a time with `ProjectSnapshotMigrator`. The migration is
non-destructive: it preserves the source, distinguishes confirmed absence
from corrupt/inaccessible/undecryptable data through typed source outcomes,
refuses to overwrite a different target, and verifies the target by reading it back. The old global LocalDB keys
are unscoped, so the host must establish ownership before migrating them into
an authenticated tenant/workspace/principal scope. This does not yet wire the
legacy synchronous providers to the scoped stores.

## Scoped provider composition

Override `projectSnapshotStorageContextProvider` with one
`ProjectPortfolioLegacyStorageContext` created from the authenticated host
session. The four legacy repositories then use their matching scoped stores.
Without an override, reading any of these repositories throws a configuration
error. There is no implicit LocalDB or in-memory fallback. This prevents
unscoped persistence from silently crossing authenticated contexts.
See [M2.13 scoped provider composition](../../../Docs/PROJECT_SCOPED_PROVIDER_COMPOSITION_M2_13.md).


## Schedule ownership boundary

The package currently owns Project portfolio/governance workflows and host-composed portfolio reads. Its JSON `ProjectSnapshotStore` backs known portfolio/preference snapshots; it is not a task schedule repository, transactional command bus or append-only audit log. Do not use it as the persistence layer for Gantt schedule edits or activity. The general legacy Project task board and Construction schedule provider are currently in-memory paths. See [Project schedule write-path audit M31](../../../Docs/PROJECT_SCHEDULE_WRITE_PATH_AUDIT_M31.md) before introducing shared schedule ownership.


## Schedule ownership (M32)

Project Management owns portfolio, lifecycle and governance—not the generic executable task aggregate. The generic schedule domain is reserved for a separate optional `ky_project_schedule` capability. Do not put tasks in `ProjectSnapshotStore`; portfolio milestones are not task aggregates. Construction retains its vertical schedule semantics. See [M32 decision](../../../Docs/PROJECT_SCHEDULE_OWNERSHIP_DECISION_M32.md).


## Generic Project Schedule boundary (M33)

Project Management remains portfolio/lifecycle/governance. Do not add executable task aggregates, task commands, dependency graphs or schedule audit persistence to this package or its ProjectSnapshotStore. Schedule summaries may be consumed as read projections through an explicit contract. See [M33 domain design](../../../Docs/PROJECT_SCHEDULE_DOMAIN_DESIGN_M33.md).
