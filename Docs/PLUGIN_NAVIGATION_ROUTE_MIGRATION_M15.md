# Plugin navigation route migration and recovery M15

## Purpose

M15 adds an explicit host-owned compatibility layer for renamed plugin
navigation destinations. Previously shared URLs can be migrated without
weakening the controller's live-registry checks or changing route ownership.

## Alias contract

- A host may configure at most 128 aliases.
- Each alias is scoped to exactly one navigation context (Home, Admin or
  Workspace) and maps one exact old plugin/contribution pair to one exact new
  pair.
- Duplicate source identities are rejected.
- Migrations are one-step; aliases are never chained. Cycles and transitive
  namespace capture are therefore impossible.
- Workspace identity and non-sensitive query state are preserved. The
  controller still checks the active workspace and context after migration.
- The canonical target must exist in the live navigation registry and its
  registered owner must equal the target plugin ID. An alias cannot grant a
  plugin another plugin's runtime ownership.

Aliases are supplied by the application host through
`PluginNavigationRouteAliases`. They are not read from plugin manifests,
remote plugin payloads, route query parameters or user-controlled storage.

## Recovery behavior

A route without a matching alias continues through the existing strict
validation path. Unknown, malformed, wrong-context, wrong-workspace,
deactivated or owner-mismatched destinations remain unavailable; the host
must not guess a destination or silently redirect to an unrelated plugin.

A successful migration selects the canonical destination. The next generated
URI uses the new plugin and contribution IDs, allowing browser history or
host persistence to converge on the canonical route after the user navigates.

## Security boundary

Route migration is compatibility, not authorization. Workspace membership,
tenant isolation, principal identity and permission checks remain owned by
trusted host/session infrastructure and the backend. Query parameters remain
bounded, non-sensitive presentation state only. Route restoration never
executes plugin commands or actions.

## Verification

The plugin host starter tests cover one-step alias resolution, query-state
preservation, duplicate and size rejection, and migration followed by live
owner validation. Run:

```sh
cd examples/plugin_host_starter
flutter test
flutter analyze
```

CI is authoritative. Do not report local Flutter results unless those
commands were actually run in an environment with the required SDK.
