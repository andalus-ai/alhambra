# Project Portfolio Read Session M2.6

Status: **host-composable read lifecycle added; legacy screen migration remains pending**.

## What changed

M2.5 introduced the portable `ProjectPortfolioReadPort`. M2.6 adds
`ProjectPortfolioReadSession`, a pure-Dart lifecycle coordinator that a host
can construct with its own read-port implementation and trusted
`ProjectStorageScope`.

The session provides:

- Explicit idle, loading, loaded and failed states.
- Immutable portfolio snapshots.
- Coalescing of concurrent initial reads.
- Explicit refresh.
- Retention of the last successful snapshot when a refresh fails.
- Latest-request-wins behavior so a slow stale response cannot overwrite a
  newer refresh.
- Single-project lookup using the same scope, with identifier normalization
  and returned-identity validation.

The session has no Riverpod, Flutter, database, network or app-global
dependency. It does not create a scope or authorize the caller.

## Composition contract

The consuming host must:

1. Resolve tenant, workspace and principal from its trusted authenticated
   context.
2. Construct a `ProjectPortfolioReadPort` adapter for its backend/query
   service.
3. Enforce authorization in that adapter or the owning service; scope values
   are partition metadata, not permission.
4. Construct and own the session in its composition root or state-management
   layer.
5. Dispose/replace the session when the authenticated scope changes.

Never reuse a session across tenant, workspace or principal changes. Construct
a new session for the new trusted scope.

## Why the legacy provider is not switched in this milestone

The current `project_portfolio_provider.dart` still composes:
- a synchronous `ProjectPortfolioRepository` backed by
  `demoProjectPortfolio`;
- locally created records backed by a legacy LocalDB adapter;
- saved-view preferences and legacy query/sort services;
- synchronous provider consumers in the existing screen tree.

The transitional `alhambra/lib/main.dart` bootstrap does not currently
register a Project read adapter or provide trusted Project scope. The
Project route tree is also not a standalone package composition root.

Switching the existing synchronous provider directly to the new port would
either break those consumers or silently substitute demo/local data for
host-owned production data. M2.6 therefore adds the safe reusable lifecycle
boundary without claiming the old screens are migrated.

The demo repository remains a legacy fixture and must not be treated as a
production source. A later UI integration milestone must migrate consumers to
asynchronous state and require host injection; demo fixtures should be
explicitly selected by demo/example hosts only.

## Validation

Focused tests cover initial loading, immutable results, request coalescing,
refresh, stale-response protection, refresh failure with stale-data retention,
scoped lookup and invalid IDs. Run the package tests and analyzer in the
repository workspace before merging; this change does not claim local test or
CI success.
