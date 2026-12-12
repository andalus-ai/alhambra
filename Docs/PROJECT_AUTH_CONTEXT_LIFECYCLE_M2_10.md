# Project authenticated host-context lifecycle M2.10

## Delivered

- Exposes the atomic `ProjectPortfolioReadContext` and preferred portfolio
  providers through the `ky_project_management` public barrel.
- Adds `ProjectPortfolioReadHostScope`, a small host-composition widget that
  owns a nested Riverpod `ProviderScope` for one authenticated Project context.
- Uses an opaque `sessionRevision` as the provider-scope key. Changing the key
  disposes the previous provider container and its cached Project read state.
- Adds widget coverage for tenant-context replacement, loading without old
  records, and a late response from the disposed context.

## Host integration

Build `ProjectPortfolioReadContext` from the same trusted authenticated
session that constructs the read adapter. Then wrap the Project feature:

```dart
ProjectPortfolioReadHostScope(
  sessionRevision: authenticatedSession.revision,
  context: ProjectPortfolioReadContext(
    port: projectReadAdapter,
    scope: ProjectStorageScope(
      tenantId: authenticatedSession.tenantId,
      workspaceId: authenticatedSession.workspaceId,
      principalId: authenticatedSession.principalId,
    ),
  ),
  child: const ProductProjectsRoute(),
)
```

The host must change the opaque revision whenever the principal, tenant or
workspace changes. Do not use a route parameter, user-editable value, or
client-provided identity as the source of trusted scope. The revision is only
a lifecycle key; it grants no access. The adapter must authorize every query.

The widget deliberately creates an isolated provider container rather than
trying to mutate an existing container in place. This prevents old cached
portfolio state from being retained as a previous value during a context
transition. The host should also remove or replace the old feature subtree
when its authenticated session ends.

## Compatibility

- The granular `projectPortfolioReadPortProvider` and
  `projectPortfolioReadScopeProvider` remain available for existing hosts.
- New integrations should override `projectPortfolioReadContextProvider`
  through `ProjectPortfolioReadHostScope`.
- No auth package, route system, persistence adapter, plugin manager or global
  service locator is added.
- This does not migrate the legacy synchronous Project screens or their
  demo/local data paths.

## Validation

Widget tests are added for context replacement and late old-context
completion. Run formatter, analyzer and tests in the repository workspace;
results must be reported from actual CI or local execution.
