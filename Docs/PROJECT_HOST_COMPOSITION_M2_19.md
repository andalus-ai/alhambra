# Project host composition M2.19

## Outcome

Adds a small, explicit composition factory to the compiled Project adapter so
embedding hosts can opt into Project through the existing
`injectedDomainPluginPacksProvider` seam without confusing Project with
edition-gated Pro plugins.

## Host API

`ProjectManagementPluginPack.create(readContext:, sessionRevision:)`
returns an immutable one-plugin list suitable for composing into the host's
existing domain plugin list:

```dart
final projectPlugins = ProjectManagementPluginPack.create(
  readContext: authenticatedProjectReadContext,
  sessionRevision: authenticatedSessionRevision,
);

final domainPlugins = [
  ...otherDomainPlugins,
  ...projectPlugins,
];

// In the host's existing composition root:
// injectedDomainPluginPacksProvider.overrideWith((ref) => domainPlugins)
```

The host owns the authenticated context, revision, ProviderScope/container
lifecycle and selection decision. The helper does not install itself, mutate
global state or make Project a default Community plugin.

## Lifecycle and security requirements

- Build the context and opaque revision from the same authenticated session.
- Rebuild the plugin list and replace/invalidate the host's authenticated
  provider container whenever principal, tenant or workspace changes.
- Do not retain a previous session's plugin instance or portfolio cache.
- The read port authorizes each request. Scope and plugin metadata are not
  authorization grants.
- Hosts that omit Project simply omit this factory from their domain plugin
  list and need not depend on `alhambra_plugin_project`.
- Do not place Project in `injectedProPluginsProvider`.

This milestone intentionally does not wire the standalone Community app to a
real Project backend: no production Project read adapter or authenticated
session source has been established. It also does not mount legacy routes,
enable writes, migrate storage or activate Gantt/Scrumboard.

## Tests and validation

The package test verifies that the factory returns exactly one Project plugin
with the supplied authenticated context/revision and that the returned list
cannot be mutated. Runtime activation/deactivation remains covered by the
M2.18 test host case.

Flutter formatting, analysis, package tests and CI are not claimed as run in
this environment. The PR's GitHub Actions result is the authoritative next
validation gate.
