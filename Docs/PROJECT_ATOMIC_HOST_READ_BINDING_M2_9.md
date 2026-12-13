# Project atomic host read binding M2.9

## Problem

The previous provider contract exposed the read adapter and trusted
tenant/workspace/principal scope as two independent Riverpod overrides. That
was compatible with host composition, but made it possible for a host to
update one value without the other during an authentication or workspace
transition.

## Delivered

- Adds immutable `ProjectPortfolioReadContext`, pairing one
  `ProjectPortfolioReadPort` with one `ProjectStorageScope`.
- Adds `projectPortfolioReadContextProvider` as the preferred single host
  override.
- Changes the read-session provider to consume the atomic context.
- Retains the two granular providers as a compatibility bridge for existing
  host overrides.
- Adds tests for atomic binding, legacy compatibility, fail-closed defaults,
  scoped single-record lookup and isolation between separate host containers.

## Host integration contract

1. Build the context from the host's authenticated session state. Never build
   tenant, workspace or principal scope from a route, query string or form.
2. Construct the port adapter for that same authenticated context.
3. Override `projectPortfolioReadContextProvider` once at the application
   composition root.
4. On principal, tenant or workspace change, replace the enclosing
   `ProviderScope`/container or invalidate the context provider and all
   dependent portfolio providers before rendering the new context.
5. The adapter must independently enforce authorization on every query.
   `ProjectStorageScope` is a partition key, not a permission token.
6. Keep the adapter and cache lifetime no broader than the authenticated
   context. Do not share a `ProviderContainer` or session cache across users
   unless the host explicitly partitions every cache by the full scope.

Example:

```dart
final readContext = ProjectPortfolioReadContext(
  port: projectRepositoryReadAdapter,
  scope: ProjectStorageScope(
    tenantId: authenticatedSession.tenantId,
    workspaceId: authenticatedSession.workspaceId,
    principalId: authenticatedSession.principalId,
  ),
);

ProviderScope(
  overrides: [
    projectPortfolioReadContextProvider.overrideWithValue(readContext),
  ],
  child: const ProductProjectsRoute(),
);
```

The example is illustrative: `authenticatedSession` and
`projectRepositoryReadAdapter` are owned by the product host, not this
package.

## Deliberate non-goals

- Does not add a Project plugin manager, route registry or global service
  locator.
- Does not create an Alhambra application auth adapter; the repository host
  composition contract explicitly assigns identity and service wiring to the
  deployable product.
- Does not authorize based on UI capability flags or scope values.
- Does not migrate the legacy synchronous screens, saved views, local
  create/edit workflows or demo repositories.
- Does not wire a default route before a real host supplies its authorized
  adapter.

## Validation

- Provider tests added for the new and compatibility contracts.
- Tests/analyzer were not executed in this workflow. Run package formatter,
  analyzer and tests in the repository workspace before merge.
