# Adaptive plugin navigation presentation M10

## Goal

Present plugin navigation contributions consistently in Home, Admin and
Workspace hosts without coupling feature plugins to shell widgets or creating a
second navigation registry.

## Presentation contract

- Hosts project their trusted, context-filtered plugin contributions into the
  existing `NavigationSection` and `NavigationItem` UI contracts.
- `AppShell` preserves the active destination by stable navigation ID when
  plugin entries are inserted, removed or reordered.
- If the active plugin destination disappears, the shell reconciles to an
  available destination. A stale index cannot invoke a removed item.
- Compact screens use a bottom navigation bar, medium screens use a navigation
  rail, and expanded screens use a persistent grouped sidebar.
- Expanded navigation retains section headings; compact and medium layouts
  use the same flattened destination order.
- Empty navigation is supported and does not construct an invalid selected
  destination for Material navigation widgets.

## Ownership and security

The UI package remains independent of plugin runtime and domain packages.
The host is responsible for projecting contributions from the plugin runtime
into UI navigation sections. Plugins do not import HomeShell, AdminShell or
WorkspaceShell.

Navigation is presentation, not authorization. Hosts may use trusted policy to
filter visible contributions, but every route, view and action must still be
authorized by its owning service/backend. A plugin view must be resolved at
selection time through the runtime and may have disappeared since the menu was
built.

## Validation

The UI tests cover grouped expanded navigation, stable active selection across
plugin removal, and the empty-navigation case on compact screens.
