# alhambra_ui package instructions

These rules supplement the repository root `AGENTS.md`.

- Keep this package presentation-only. Do not add plugin lifecycle, plugin registries, routing policy, persistence, tenant scope, authorization, analytics fetching or service location.
- Dashboard profiles are host-selected presentation configuration. Dashboard section contributions are compiled widget builders adapted by the host from the existing plugin API/runtime.
- Never introduce a second dashboard plugin API, contribution registry or lifecycle. Reuse `alhambra_plugin_api` and `alhambra_plugin_runtime` at the host boundary.
- Keep Dashboard independent from HomeShell and AdminShell. A dashboard may be rendered standalone or placed by a host inside either shell.
- Keep profile selection, trusted scope, permissions, data fetching, and persisted user preferences outside this package.
- Test deterministic ordering, absent optional contributions, duplicate IDs, empty states, responsive constraints and accessibility behavior.
- Run `dart format`, `flutter analyze` and focused widget tests from this package. Report actual outcomes; do not infer CI success.

## Unified design-system boundary

- Treat this package as the canonical shared presentation foundation for every Alhambra capability, including F&B. Do not add a dependency on any vertical module.
- Keep generic design tokens and reusable controls domain-neutral. Components accept immutable presentation data and callbacks; they do not import domain models/enums, fetch data, own workflows, authorize actions or persist state.
- Vertical packages retain domain-to-visual mappings and workflow compositions. For example, Kitchen owns the mapping from `FnbServiceStatus` to color/icon and owns ticket/station/production compositions; shared UI may provide the badge, pill, chip, card and layout primitives those compositions use.
- Prefer theme semantic roles and typography roles over hard-coded brand/status colors. Support light/dark themes, text scaling, RTL, localization, keyboard/focus behavior, semantics and responsive constraints.
- Do not harvest or bulk-move `design_system/components/**`; it is a legacy/reference source tree, not a package. Promote only audited, domain-neutral components with traced consumers and tests.
- Preserve the existing public barrel while consolidating implementations. Any future internal package split requires an explicit dependency graph, downstream compatibility facade and evidence that the boundary needs independent versioning.
- Do not create a second component registry, plugin API, design-token engine or application shell.
- Follow `Docs/capabilities/fnb/FNB_DESIGN_SYSTEM_EXTRACTION_M1.md` for the F&B component inventory and staged migration gates.

## Search component consolidation

- Use `AHSearchField` for atomic search-input presentation and `AHSearchQuery` for the backend-neutral request contract.
- Build the unified `AHSearch` composite on these existing owners; do not replace or duplicate them.
- Keep query state, controllers, debounce, search execution, field definitions, validation, authorization, persistence and result navigation in the consuming capability or host.
- Keep filter field keys and domain-specific labels in the owning capability. Translate query contracts through a host adapter; never couple this package to Numou or a specific search backend.
- Advanced filters are opt-in. Preserve a lightweight simple-search path.
- Treat `SearchField` as a deprecated compatibility API; do not build new consumers on it.
- Reuse `SearchOverlay`, `SearchResultsView` and `UiSearchResult` where their existing global-search contract fits. Do not create parallel search registries or result engines.
- Follow `Docs/capabilities/ui/AH_SEARCH_FOUNDATION.md` for query semantics and security boundaries.

## Form input consolidation

- Use `AHTextFormField` for new domain-neutral Material text-form presentation.
- Keep controllers, focus lifecycle, parsing, validation rules, persistence and submit workflows in the consuming capability.
- Keep `AlhambraTextField` as a deprecated compatibility API; do not create new consumers on the legacy name.
- Do not move vertical-specific number/date/select behavior or validation semantics into this package.

## Atomic, composite and domain-specific components

- Follow `Docs/architecture/UI_COMPONENT_COMPOSITION_MODEL_M0.md`: atomic primitives own neutral visual behavior; composites combine atomics into domain-neutral patterns only when real cross-capability reuse exists; domain-specific components map capability state/policy to presentation and remain in the owning capability.
- Do not promote one-capability compositions into `alhambra_ui` merely because they contain shared primitives. Keep capability semantics and workflow mapping out of this package.
- Shared composites accept presentation data and caller-owned callbacks/actions. They do not fetch data, authorize, persist, route or mutate domain state.
- Example: `AHStatusPill` is atomic; a neutral `AHReportStatus` pattern could be composite if multiple capabilities need the same report-status presentation; `FinancialReportReleaseStatus` remains Finance-owned and maps Finance states to shared visual primitives.
- Names in the architecture document are illustrative proposals, not existing public APIs. Add them only after consumer evidence and tests.

## Icon badge primitive

- Use `AHIconBadge` for neutral icon-in-container presentation. Supply semantic colors from the consuming capability when the icon carries domain meaning.
- Keep tone/status resolution, domain labels and card/header compositions in the owning capability. Compatibility facades should delegate rather than fork rendering.
