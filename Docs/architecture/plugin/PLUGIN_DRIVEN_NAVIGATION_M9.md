# Plugin-driven navigation M9

## Goal

Make the existing plugin navigation contribution API safe to consume as a
live shell navigation model. M9 deliberately reuses
`PluginContext.ui.navigation` and `ExtensionRuntime.navigation`; it does not
introduce a second navigation registry or a second plugin lifecycle.

## Runtime behavior

- Navigation groups are registered with the activating plugin ID.
- A group or item ID may be updated by its current owner, but another plugin
  cannot take over that ID.
- The registry exposes a monotonically increasing `revision` and
  `ChangeNotifier` notifications so host shells can rebuild when contributions
  change.
- Groups and items are returned in deterministic order (order, then stable ID).
- Contributions can target Home, Admin and Workspace contexts. The default exposes an item in all three for backward compatibility; hosts can filter groups and items from the same registry.
- Plugin deactivation removes both its navigation items and its groups through
  the existing owner-cleanup path.
- Repeated owner cleanup is harmless and does not emit a redundant revision.

## Host integration

A host can listen to `PluginManager.runtime.navigation` and derive Home,
Admin, Workspace or other shell navigation from the same registry. The shell
chooses which groups to render and how to present them; plugins remain unaware
of the host's shell widgets.

A host should resolve a selected item's `viewId` through the existing runtime
view registry, or invoke its registered action. It must handle missing views
and stale selections because plugin activation can change between render and
selection.

Navigation visibility is not authorization. Hosts and owning services must
still enforce permissions and tenant/workspace boundaries when a destination
is opened or an action is invoked.

## Validation

The runtime tests cover activation/deactivation notifications, owner cleanup,
stable state after cleanup, and rejection of cross-plugin group/item takeover.
