# F&B UI extraction into the Alhambra unified design system — M1

**Status:** source inventory and ownership decision. No component has been moved in this milestone.

## Purpose

F&B has accumulated useful operational UI patterns, but its vertical packages must not become the design system for the rest of Alhambra. Extract genuinely domain-neutral presentation primitives into the shared Alhambra UI foundation; keep F&B meaning, workflow composition and operator surfaces in their owning F&B capabilities.

The intended consumer direction is:

`other capability modules / F&B vertical modules → shared Alhambra design system`

Never:

`shared Alhambra design system → F&B`

## Verified repository baseline

The repository already has a maintained reusable UI package at `packages/alhambra_ui`. Its public barrel exports:

- Theme tokens: spacing, dimensions, semantic colors, typography and `AlhambraTheme`.
- Generic components: button, card, text field, data table, dialog and badge.
- Loading/empty/error/unauthorized states and feedback surfaces.
- Responsive layouts, dashboard composition, navigation, workspace and shell presentation.

The package is presentation-only and depends on `alhambra_core`, not on F&B. Its package rules explicitly prohibit plugin lifecycle, persistence, tenant scope, authorization, analytics fetching and service location.

By contrast, `design_system/components/` is a large legacy/reference source tree with no package manifest at that directory. It contains mixed screens, feature modules, business flows, demo pages and widgets. It is not a publishable design-system package and must not be treated as the canonical component library or bulk-moved.

F&B's current component inventory shows a mixed boundary:

| Existing source | Classification | Decision |
|---|---|---|
| `ky_fnb_core` models and summaries | F&B domain vocabulary | Keep in F&B Core; progressively keep pure-Dart/domain-only. |
| `FnbStatusBadge` | Generic icon/status presentation primitive | Candidate to consolidate into shared UI; retain a compatibility facade during migration. |
| `FnbStatusPill` | Generic semantic status presentation | Candidate to consolidate into shared UI; status meaning/colors remain caller supplied. |
| `FnbMetricChip` | Generic icon + compact label primitive | Candidate to consolidate into shared UI; F&B metrics remain F&B-owned data. |
| `kitchenStatusColor`, `kitchenStatusIcon` | Kitchen status-to-visual policy | Keep in Kitchen; it maps Kitchen domain states to presentation. |
| `KitchenTicketCard`, station boards, queue lists, handoff and production panels | Kitchen workflow compositions | Keep in Kitchen; compose shared primitives. |
| Restaurant floor, seating and reservation screens | Restaurant workflow compositions | Keep in Restaurant; compose shared primitives. |
| Legacy `design_system/components/**` screens and feature folders | Mixed legacy/reference source | Inventory and migrate one cohesive component at a time; do not bulk export. |

The current `ky_fnb_core` public barrel exports both domain models and Flutter widgets. That is a real separation opportunity, but moving widgets directly into a new generic package would incorrectly make F&B-specific APIs part of the global design system.

## Target architecture

The target is a layered, reusable system, not a second plugin framework:

1. **Design tokens** — semantic color roles, typography roles, spacing, sizing, radii, elevation, motion and breakpoints. Components consume roles, not F&B-specific colors or raw one-off values.
2. **Foundation primitives** — surfaces, text styles, icons, interaction/focus/disabled states, constraints and accessibility helpers.
3. **Reusable components** — buttons, badges, chips, cards, fields, selectors, menus, dialogs, sheets, tabs, lists, tables, navigation affordances and feedback.
4. **Composed patterns** — empty/loading/error panels, metric groups, filter bars, detail panels and responsive master/detail patterns. Keep them generic and data/callback driven.
5. **Capability components** — F&B-specific ticket cards, station pressure panels, menu/recipe views, reservation/floor components; other modules own their own semantic compositions.
6. **Product composition** — host chooses shells, layouts, feature contributions and theme configuration. The design system does not choose product capabilities or own routing/data access.

### Package strategy

- Treat `packages/alhambra_ui` as the current canonical shared UI API and migration destination.
- Do not create another design-system package until an extraction proves a dependency boundary that `alhambra_ui` cannot safely own.
- If the component inventory demonstrates that tokens/primitives need independently versionable packages, propose a separate package split with a dependency graph and compatibility plan first. Do not split just to create more package names.
- Keep existing public `alhambra_ui` exports stable. If internals are later separated, preserve facade exports and test downstream package compatibility.
- Keep `ky_fnb_core` focused on F&B domain contracts. A later UI separation may introduce an F&B presentation package only for shared F&B compositions actually consumed by multiple F&B capabilities; it must depend on shared Alhambra UI and F&B contracts, never the reverse.
- Other capability packages may depend on shared Alhambra UI, but must not depend on `modules/fnb/**` to obtain generic controls.

## Component API rules

- Components accept immutable presentation values and callbacks; they do not fetch data or own business workflows.
- Prefer semantic variants and `Theme.of(context).colorScheme` / `textTheme` roles over caller-supplied arbitrary colors as the default path. Explicit overrides may remain for exceptional branded/status contexts.
- Support disabled, loading, selected, focused, hovered, pressed, error and read-only states where relevant.
- Respect text scaling, RTL, localization, keyboard navigation, screen readers and minimum touch targets.
- Provide responsive behavior without assuming phone-only or desktop-only composition.
- Keep layout primitives separate from application shells and product navigation policy.
- Avoid one-off component proliferation: consolidate by behavior and accessibility contract, not by visual resemblance alone.
- Do not encode domain enums such as `FnbServiceStatus` in shared components. Pass semantic visual intent or theme roles from the owning capability.
- Do not add repositories, providers, routers, tenant identifiers, authorization checks or persistence to reusable components.

## Migration sequence

### M1 — inventory and ownership (this milestone)
- Establish the current shared UI package as the canonical destination.
- Classify F&B widgets into generic primitives, F&B semantic adapters and workflow compositions.
- Set dependency direction and compatibility requirements.

### M2 — shared primitive consolidation
- Design a small token-aware API for status badge/pill and metric chip behavior using the existing Alhambra UI theme.
- Add focused widget tests for semantics, text scaling, overflow, RTL, disabled/tooltip behavior and theme variants.
- Keep F&B public imports working through compatibility exports/adapters where technically safe.
- Migrate one Kitchen consumer and one non-F&B consumer to prove the shared API is genuinely domain-neutral.

### M3 — F&B presentation/domain separation
- Trace all imports, public exports, package dependencies, tests and consumers of the current `ky_fnb_core/src/widgets/**` files.
- Move only F&B-specific cross-capability presentation patterns into an optional F&B UI boundary if multiple F&B packages actually share them.
- Keep F&B domain models and summaries independent of Flutter where possible.
- Keep Kitchen-only and Restaurant-only compositions in their owning packages.

### M4 — legacy component harvesting
- Inventory `design_system/components/**` by behavior and consumer.
- Promote only clean, domain-neutral components with tested public APIs.
- Keep business screens and vertical feature flows in their owning capability packages.
- Freeze/forward legacy paths only after import, route, provider, generated-code and persisted-data audits.

## Acceptance gates

- No dependency from `packages/alhambra_ui` to `modules/fnb/**`.
- No generic component imports a F&B model or enum.
- F&B and at least one unrelated capability can consume the same component API.
- F&B-specific state mapping and workflow compositions remain in F&B.
- Public barrels and legacy consumer paths remain compatible until an explicit deprecation/migration is complete.
- Widget tests cover light/dark themes, responsive constraints, semantics, text scaling, RTL and interaction states.
- Formatter, analyzer and tests are run in the actual package workspace; report exact results.

## Explicit non-goals

- No F&B business logic moved into the design system.
- No new plugin manager, component registry, service locator or application shell.
- No bulk migration of the legacy `design_system/components` tree.
- No breaking removal of `ky_fnb_core` widget exports in the inventory milestone.
- No claim that a docs-only milestone has validated Dart compilation or runtime behavior.
