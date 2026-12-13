# Dashboard Composition Profiles — M10

## Purpose

M10 makes dashboard content selectable by product composition. A host can ship a Project-only dashboard, a Commerce-only dashboard, or a combined Project + Finance dashboard without making unrelated modules mandatory.

## Contracts

- `DashboardProfile` is product-owned configuration: a stable profile ID and ordered section contribution IDs.
- `DashboardSectionContribution` is a compiled presentation contribution supplied by the host. It contains a stable ID, title, optional description and widget builder.
- `DashboardComposition` renders only the contributions selected by the profile, in profile order. Contributions not selected are ignored; selected IDs missing from the current compiled bundle are safely skipped.
- Duplicate contribution IDs resolve deterministically to the first supplied contribution. The host should additionally report duplicate registration at its plugin composition boundary.
- An optional host empty-state builder handles profiles whose selected sections are unavailable.

## Plugin integration boundary

The host adapts already-resolved UI contributions from `alhambra_plugin_runtime` (for example, compiled `UiCustomWidgetContribution` values) into the dashboard presentation contract. M10 does not create a dashboard plugin base class, registry, lifecycle, package manifest, or runtime loader. Existing plugin ownership and cleanup remain in the established plugin API/runtime.

## Product profiles

Example host configuration:

- Project-only: `project.tasks`, `project.health`, `project.analytics`.
- Commerce-only: `commerce.orders`, `commerce.revenue`, `commerce.inventory`.
- Project + Finance: `project.tasks`, `finance.cashflow`, `project.health`.

The corresponding modules remain independently selectable; the dashboard UI package has no dependency on Project, Commerce, Finance, plugin runtime, identity, or persistence.

## Ownership and safety

- The product host selects the profile and compiled contribution set.
- The plugin runtime owns plugin activation, contribution registration and cleanup.
- The host/service boundary owns tenant scope, authorization and data access. A profile or visible section is never an authorization grant.
- The host owns persistence, user customization, migration and conflict handling for preferences. M10 profile objects are immutable configuration only.
- Dashboard remains a feature surface that can render standalone or inside HomeShell/AdminShell; it does not select or depend on either shell.

## Validation

The focused `alhambra_ui` workflow formats, analyzes and runs dashboard presentation/composition widget tests. CI results must be inspected on the PR; adding a workflow does not imply a successful run.
