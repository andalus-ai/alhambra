# Project portfolio read boundary — M2.5

## Implemented

- Added `ProjectPortfolioRecord`, a portable read record with no Flutter import.
- Kept `ProjectPortfolioItem` as a source-compatible Flutter-facing subtype; its existing import path continues to export the record types and retains the health presentation extension.
- Added `ProjectPortfolioReadPort` for host-composed portfolio and single-project reads.
- Added `CallbackProjectPortfolioReadPort` to adapt host-owned query services without a service locator.
- The callback adapter forwards the explicit tenant/workspace/principal scope, returns an unmodifiable portfolio list, normalizes requested project IDs and rejects a mismatched single-record result.
- Added contract tests for scope propagation, immutability, identifier validation and result identity.

## Security and ownership

The port accepts `ProjectStorageScope` only to partition a query. Scope values are not proof of identity or authorization. The host must derive them from trusted context and enforce authorization in its adapter. No Kaysir, LocalDB, networking, identity or plugin-runtime dependency is introduced.

## Compatibility

Existing `ProjectPortfolioItem` construction and the old model import path are retained. This milestone does not change the legacy portfolio provider, demo repository, persisted JSON shape, query semantics or screen routing. The new read port is additive and is not yet wired into the legacy Riverpod provider; host composition migration is a subsequent step after a real host adapter is available.

## Validation status

Tests were added but have not been run in this execution. CI evidence must be checked on the PR before describing the package as validated. The legacy query/sort services still include Flutter presentation dependencies; this milestone isolates the portfolio record and host read contract, not the entire portfolio query stack.
