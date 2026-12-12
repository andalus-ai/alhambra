# ky_project_management

Project portfolio, governance and management capabilities for Alhambra.

## Public API

Import `package:ky_project_management/ky_project_management.dart` for:

- Canonical Project Core identifiers, references, status and date ranges.
- Project custom attribute definitions, normalization and value parsing.
- Project domain-pack templates and risk-rule definitions.
- Project finance planning/ledger record types.
- Project form focus/query contract.

The barrel deliberately does not export screens, route registration, demo
repositories, app-global providers or visual-only portfolio projections.

## Ownership

This package owns project lifecycle, portfolio and governance workflows.
Finance posting and accounting remain owned by the Finance capability; the
project finance records here are workflow/planning projections, not a ledger
of record. Schedule and board interaction remain owned by Gantt and
Scrumboard respectively.

## Migration boundary

Existing screens, services and repositories remain in their original
locations. They are not all yet suitable as stable plugin APIs: some depend on
application routing, demo data, Flutter presentation types or neighboring
feature packages. New cross-plugin integrations must use core identifiers and
host-injected ports rather than those implementation details.

## Development

Run package checks from this directory with `flutter test` and
`flutter analyze`. The package is currently repository-local and is not
published to pub.dev.

## Host-owned persistence

Project Management uses `ProjectSnapshotStore` rather than an
application-specific database package. The host supplies a
`CallbackProjectSnapshotStore` with an explicit tenant, workspace and
principal scope. This scope partitions storage; it is not an authorization
grant. The host remains responsible for authorization, encryption, durability,
concurrency and transaction guarantees.

## Host portfolio reads

Use `ProjectPortfolioReadPort` for host-composed portfolio queries and
`ProjectPortfolioRecord` as the Flutter-independent read projection. The host
must supply trusted tenant/workspace/principal scope and enforce authorization
in its adapter. `ProjectPortfolioItem` remains a transitional Flutter-facing
subtype.

New Riverpod consumers can use
`projectPortfolioRecordsProvider` and
`projectPortfolioRecordProvider` from
`project/states/project_portfolio_read_providers.dart`. The preferred host
integration is one override of `projectPortfolioReadContextProvider`, supplying
an immutable `ProjectPortfolioReadContext` that pairs the authorized read
adapter with the trusted tenant/workspace/principal scope. The two granular
providers remain available as a compatibility bridge. Defaults fail closed;
they do not fall back to demo data. Replace the enclosing ProviderScope or
container, or invalidate the context and dependent providers, when the
authenticated scope changes. The adapter must authorize each query; scope is
not permission.

The legacy synchronous portfolio provider and screens still use demo/local
records and have not yet been migrated. Do not treat this transitional UI path
as production host data.
