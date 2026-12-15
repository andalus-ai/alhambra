# Alhambra Project plugin

This package is the compiled Alhambra host adapter for the Project portfolio
read capability. It reuses the existing Alhambra plugin API/runtime and the
portable asynchronous read surface owned by `ky_project_management`.

## Current scope

- Registers one Project portfolio view and one navigation entry.
- Renders `ProjectPortfolioReadScreen` inside
  `ProjectPortfolioReadHostScope`.
- Requires a `ProjectPortfolioReadContext` and non-empty authenticated
  `sessionRevision` from the host composition root.
- Declares `andalus.project.portfolio.read`; this is metadata, not an
  authorization grant.

This first adapter is intentionally read-only. It does not register the
legacy GoRouter route catalog, demo-backed screens, Gantt, Scrumboard,
Finance, project mutations or a storage backend.

## Host composition

Construct the context from the same authenticated session that the host uses
for authorization. The read port must authorize every request; tenant,
workspace and principal fields are partition context, not proof of permission.
Recreate the plugin instance and its session revision whenever principal,
tenant or workspace changes.

Add the compiled plugin to the existing
`injectedDomainPluginPacksProvider` override:

```dart
ProjectManagementPlugin(
  readContext: authenticatedProjectReadContext,
  sessionRevision: authenticatedSessionRevision,
)
```

Do not add it to the Pro-edition plugin list. Hosts that do not select Project
must not depend on this package.

## Lifecycle

The adapter uses `AlhambraPlugin.activate/deactivate`,
`ViewRegistrar` and `NavigationRegistrar`. The existing `PluginManager`
owns contribution cleanup. No second registry or plugin lifecycle is added.

## Validation

Run package tests from the repository's Flutter workspace:

```sh
cd packages/alhambra_plugin_project
flutter pub get
flutter test
flutter analyze
```


## Authorization decorator (M2.20)

Use `AuthorizedProjectPortfolioReadPort` around a host-owned read port and bind it to a `ProjectPortfolioAuthorizationContext` constructed from the verified principal and trusted scope. Every query is authorized before the delegate runs. The delegate must still enforce tenant/workspace predicates against the data source; this package does not provide a database adapter. See [the M2.20 contract](../../Docs/PROJECT_AUTHORIZED_READ_ADAPTER_M2_20.md).

## Tenant-safe read projection (M2.21)

The portable `ProjectPortfolioRecord` accepts optional `tenantId` and `workspaceId` fields for compatibility. When using `AuthorizedProjectPortfolioReadPort`, every returned record must include authoritative, non-empty values matching the trusted query scope. The host must populate them from persisted row identity and enforce tenant/workspace predicates in its actual query; never copy request scope onto a response as a substitute for row identity. See [the M2.21 contract](../../Docs/PROJECT_TENANT_SAFE_READ_CONTRACT_M2_21.md).

 
## Host read-adapter conformance (M2.22)

Add `alhambra_project_test` to the host package's `dev_dependencies` and
run `ProjectPortfolioReadConformanceSuite` against a disposable tenant and
workspace with deterministic existing/absent project fixtures. The suite
probes cross-tenant and cross-workspace scope rejection. Keep separate tests
for authorization-before-query ordering and policy-service failure. See
[the M2.22 contract](../../Docs/PROJECT_READ_ADAPTER_CONFORMANCE_M2_22.md).
