# Reusable Home and Admin Shell Composition (M4)

**Status:** architecture and migration contract. This milestone reuses existing Alhambra shell, layout, navigation, and plugin APIs; it does not introduce a second shell runtime or plugin registry.

## 1. Product model

A deployable application is composed from three independent concerns:

1. **Application host** — owns bootstrap, identity, trusted scope, authorization, service adapters, routing, persistence, and compiled plugin bundles.
2. **Shell experience** — owns the frame, navigation model, responsive layout choice, shell regions, and placement policy.
3. **Feature modules** — own a focused user capability and contribute views, navigation, commands, settings, or other supported UI contributions.

The dependency direction is:

`application host -> shell experience + compiled modules -> Alhambra public contracts`

A module MUST NOT require a particular shell. A shell MUST NOT own a module's domain logic.

## 2. Home and Admin are experiences, not separate application frameworks

Alhambra should support reusable experience presets over shared shell infrastructure:

| Experience | Primary audience | Typical composition |
|---|---|---|
| Home | End users, members, operators | Personal overview, assigned work, recent activity, shortcuts, notifications, pinned modules |
| Admin | Organization and platform administrators | Organization/user/role management, module configuration, operational health, audit and policy surfaces |
| Workspace (optional) | Focused work context | Project, customer, finance, inventory or other workspace-specific views |

These are composition presets, not hard-coded route trees. A host can provide only Home, only Admin, both, or a custom experience. A product may rename or customize labels without changing the underlying module contracts.

Home and Admin may share visual components and layout implementations, but their navigation models and default contribution sets should remain distinct. Do not infer administrator privileges from selecting the Admin experience or displaying an Admin navigation item.

## 3. Existing contracts to reuse

The repository already contains most of the required primitives:

- `alhambra_ui`: `AppShell`, `ShellConfig`, `ShellController`, `AdaptiveScaffold`, responsive/split/detail layouts, navigation items/sections/registry, and workspace presentation widgets.
- `alhambra_plugin_api`: `AlhambraPlugin`, `PluginContext`, view/navigation/command/settings contributions, `ShellRegions`, `ShellRegionContribution`, `ShellLayoutState`, `ApplicationProfile`, and layout compatibility contracts.
- `alhambra_plugin_runtime`: plugin lifecycle and contribution composition.

Do NOT add `HomePlugin`, `AdminPlugin`, a second `ShellRegistry`, another navigation registry, another plugin lifecycle manager, or a parallel module manifest. Home/Admin are host-selected shell configurations that compose existing contributions.

The current `AppShell` is a useful basic scaffold, not yet a complete Home/Admin experience implementation. Its limitations (including flat navigation projection and generic expanded navigation chrome) must be handled as implementation gaps, not worked around with duplicate registries.

## 4. Module contract

A module is an independently activatable feature contribution. It may contribute one or more views and related navigation/commands/settings using existing plugin contracts.

Examples:

- Dashboard: overview and visualization; may be placed in Home, Admin, a workspace, or a standalone application.
- Projects: project list/detail, planning, Gantt, board, and project reports; may appear in Home as assigned/recent work and in a Project workspace as the full feature.
- Identity administration: user, membership, role and policy management; normally contributed to Admin, but remains a module rather than an Admin-owned implementation.
- Notifications: notification center and preferences; may be available in Home and Admin with different scoped views.

A module contribution should express placement intent and required UI capabilities, not a mandatory shell identity. The host decides which experience receives it. If the existing contribution API cannot express a required placement constraint, extend that API additively and centrally rather than creating a shell-specific plugin base class.

## 5. Layouts are orthogonal to experiences

Home and Admin can each use multiple layouts. Layout selection is responsive and host-configured; it is not a feature-module concern.

Supported layout families may include:

- Sidebar + top bar + content.
- Navigation rail + content.
- Bottom navigation + content.
- Workspace tabs.
- Split view / master-detail.
- Dense administration console.
- Minimal content shell for embedded or standalone modules.

The same layout implementation can serve both Home and Admin when it meets their capability requirements. Layout compatibility is determined by `ApplicationProfile` and `LayoutProfileRequirements`; preference hints are advisory. Layout selection MUST be deterministic and MUST NOT act as authorization.

## 6. Navigation and access control

Navigation visibility is presentation only. The host may filter contributions for usability, but protected data and commands must still be authorized by the owning backend/service.

Rules:

- Resolve the authenticated principal and tenant/organization scope in trusted host infrastructure.
- Apply authorization to every protected query and command at the service boundary.
- Never grant access because a module is compiled, activated, visible, or placed in Admin.
- Keep Home and Admin navigation definitions separate from domain service implementations.
- Preserve stable contribution IDs and deterministic ordering.
- When a contribution is unavailable, expose a clear disabled/hidden state according to host policy; do not silently route to an unrelated module.

## 7. Responsive and customizable composition

A shell experience should be expressible as configuration over existing primitives:

- experience identity and title/branding;
- navigation sections and contribution placement;
- shell region definitions and allowed contribution kinds;
- default layout ID and compatible fallback layouts;
- host-provided actions/status surfaces;
- optional user-customizable layout state.

Persisted layout state is presentation state only. It must be versioned and validated when restored. Unknown contribution IDs, invalid region IDs, out-of-range sizes, or incompatible layouts must be handled safely with deterministic defaults. Never persist authorization decisions as layout state.

## 8. Package ownership and dependency direction

Keep the first implementation in the existing `alhambra_ui` and `alhambra_plugin_api` packages unless a concrete dependency analysis proves a separate package is needed.

| Concern | Owner |
|---|---|
| Generic shell widgets and responsive layout rendering | `alhambra_ui` |
| Shell region and module contribution contracts | `alhambra_plugin_api` |
| Plugin activation/deactivation and contribution lifecycle | `alhambra_plugin_runtime` |
| Host selection of Home/Admin, trusted scope and authorization | Product application composition root |
| Dashboard, Project, Identity Admin, Notifications domain behavior | Their feature modules / owning products |

Do not make `alhambra_ui` depend on identity, workspace persistence, analytics, networking, or a global service locator. Do not make plugin API depend on Flutter widgets or product domain models.

## 9. M4 acceptance criteria

- [x] Audit existing shell, layout, navigation, shell-region, profile and plugin contracts before proposing new packages.
- [x] Establish Home/Admin as host-selected experiences over shared shell infrastructure.
- [x] Establish modules as shell-independent contributions.
- [x] Define the authorization boundary and reject UI visibility as permission.
- [x] Record package ownership and explicitly prohibit duplicate registries/lifecycle APIs.
- [ ] Add focused contract tests for module placement and host-selected experience composition.
- [ ] Implement Home experience configuration using existing contribution registries.
- [ ] Implement Admin experience configuration using the same infrastructure with a distinct navigation policy.
- [ ] Improve AppShell rendering to consume navigation sections and configurable branding/regions.
- [ ] Add responsive widget tests and migrate one real module as a host integration example.

## 10. Next milestones

- **M5 — Home experience:** implement a reusable Home composition preset, personal/assigned/recent contribution placements, and host integration tests.
- **M6 — Admin experience:** implement a distinct Admin preset and navigation policy; demonstrate fail-closed authorization in the host adapter.
- **M7 — Layout composition:** unify responsive layout selection and configurable shell regions without duplicating existing layout APIs.
- **M8 — Module placement:** integrate Dashboard and Project contributions across Home, Admin, and workspace contexts.
- **M9 — Legacy migration:** migrate existing standalone app screens only after parity tests; remove duplicate legacy mechanisms consumer by consumer.

M4 is an architecture contract and inventory milestone. It does not claim that Home/Admin presets or full module placement are already implemented.
