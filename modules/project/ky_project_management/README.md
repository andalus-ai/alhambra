# ky_project_management

Project portfolio, governance and management capabilities for Alhambra.

## Public API

Import `package:ky_project_management/ky_project_management.dart` for canonical Project Core types, Project custom attributes, domain packs, finance planning records, host storage/read ports, portfolio records and async portfolio read integration.

The barrel deliberately does not export legacy routes, demo repositories or screens.

## Ownership

This package owns project lifecycle, portfolio and governance workflows. Finance posting and accounting remain owned by the Finance capability; project finance records are workflow/planning projections, not a ledger of record. Schedule and board interaction remain owned by Gantt and Scrumboard.

## Host-owned persistence

Use `ProjectSnapshotStore` for host persistence. The host supplies an explicit tenant, workspace and principal scope. This scope partitions storage; it is not an authorization grant. The host remains responsible for authorization, encryption, durability, concurrency and transaction guarantees.

For legacy portfolio compatibility, `ProjectPortfolioLegacyStorageContext` creates two scoped snapshot stores for the existing created-project and saved-view contracts. It preserves their versioned keys while passing the same trusted scope to every operation. The legacy Riverpod providers still instantiate local database adapters and are not yet wired to this context.

## Host portfolio reads

Use `ProjectPortfolioReadPort` and `ProjectPortfolioRecord` for host-composed portfolio queries. Override `projectPortfolioReadContextProvider` through `ProjectPortfolioReadHostScope`, pairing the authorized adapter with trusted tenant/workspace/principal scope from the same authenticated session.

Change the opaque `sessionRevision` whenever principal, tenant or workspace changes. This replaces the nested provider container so old cached records and in-flight provider state cannot be reused by the new context. The revision is not an identity or permission. The adapter must authorize every query.

The granular port/scope providers remain as a compatibility bridge. Defaults fail closed and do not fall back to demo data. Legacy synchronous screens and their demo/local data paths have not yet been migrated; do not treat this transitional UI path as production host data.

## Development

Run package checks from this directory with `flutter test` and `flutter analyze`. The package is currently repository-local and is not published to pub.dev.
