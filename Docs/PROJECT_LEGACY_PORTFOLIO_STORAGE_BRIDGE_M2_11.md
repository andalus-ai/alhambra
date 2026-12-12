# Project legacy portfolio storage bridge M2.11

## Why this milestone exists

The legacy portfolio still has two independent persistence streams:

- created-project records used by create/edit workflows;
- portfolio-view preferences used by search, filters, sort, view presets and table profiles.

The repositories already accept the generic `ProjectSnapshotStore` port, but the legacy provider tree still constructs local application database adapters. Replacing the portfolio screen with the async read screen would discard important workflows and would not migrate their persisted state.

## Delivered

`ProjectPortfolioLegacyStorageContext` is an opt-in host adapter factory that binds both repositories to one `ProjectStorageScope` and two unchanged, versioned storage keys:

- `project.created_portfolio.snapshot.v1`
- `project.portfolio_view.snapshot.v1`

The host supplies snapshot read/write callbacks. Each callback receives the trusted tenant/workspace/principal scope and key. The context exposes the existing repository APIs, preserving their JSON shapes and service behavior.

## Host integration

Construct one context from the authenticated host session and inject its repositories into the legacy provider composition:

```dart
final legacyStorage = ProjectPortfolioLegacyStorageContext(
  scope: trustedProjectStorageScope,
  readSnapshot: hostReadProjectSnapshot,
  writeSnapshot: hostWriteProjectSnapshot,
);

final createdProjects = legacyStorage.createdProjects;
final viewPreferences = legacyStorage.viewPreferences;
```

The host remains responsible for authorization, encryption, durability, atomic writes, concurrency control, backup and retention. Scope is a partition selector, not an authorization grant. The callbacks must enforce access and partition storage on all three scope fields.

## Compatibility and explicit non-migration

- Existing repository constructors and JSON formats are unchanged.
- Existing local database adapters and legacy providers are unchanged in this milestone.
- The legacy route is not switched to the host context automatically; no authenticated composition root for this Project package was identified in the current Alhambra host.
- No data is copied, renamed or deleted. Hosts must plan a one-time migration from existing local keys before replacing the local adapter.
- This does not make the old screen multi-tenant-safe until its provider composition actually uses this context.

## Validation

Tests cover stable key separation, tenant/workspace/principal partitioning, normalized scope, callback propagation and immutable snapshot writes. Run package formatting, analysis and tests in CI before relying on this adapter in production.
