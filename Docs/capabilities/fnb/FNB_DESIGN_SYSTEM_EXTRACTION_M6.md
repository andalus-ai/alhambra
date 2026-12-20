# F&B design-system extraction — M6

## Goal

Consolidate reusable search-input presentation in the existing
`packages/alhambra_ui` foundation while preserving capability-owned search
state and behavior.

## Audit findings

The shared UI package already contains `SearchField`, `SearchOverlay`,
`SearchResultsView` and `UiSearchResult`. The existing field owns an
internal controller, accepts only an initial value, and does not synchronize
subsequent external value changes.

Restaurant separately implements a controlled field with query synchronization,
a clear affordance and theme-aware input decoration. Commerce contains several
other search controls, but some are deliberately specialized: POS product
search has focus/shortcut behavior; customer and order search have different
query contracts; inventory delegates to a shared application-level search
field. Those should not be flattened into one component without preserving
their distinct interaction contracts.

## Shared primitive

`AHSearchField` is added beside the existing shared search infrastructure.
It accepts a caller-owned `TextEditingController`, query callbacks, optional
submission/clear behavior, focus and input options, dimensions, leading and
trailing widgets, and theme-aware decoration.

It does not own debounce, search execution, query normalization, result
models, filtering, navigation, authorization or persistence.

The existing `SearchField` API remains as a deprecated compatibility adapter
over `AHSearchField`; its original constructor remains available, and
`initialValue` updates are now synchronized.

## F&B migration

`RestaurantSearchField` remains a source-compatible facade with its existing
`value`, `onChanged` and `hintText` contract. Its duplicated TextField
decoration and clear-button rendering now delegate to `AHSearchField`.

Restaurant retains query state, localized hint text, filtering behavior and
all result composition. Search overlay/results remain in the existing shared
search subsystem.

## Deliberate non-migrations

- POS product search remains specialized because it owns focus-node lifecycle,
  F2 shortcut affordance and animated focus presentation.
- Customer and order search keep their distinct query contracts and are not
  forced into a shared workflow abstraction.
- Inventory's `InventorySearchField` already delegates to an application-level
  `AppSearchField`; its source path needs separate resolution before changing
  ownership or adding dependencies.
- No search provider, search registry, debounce engine or result-state
  framework is introduced.

## Validation

Focused widget tests cover query changes, clear behavior, external controller
updates and custom leading/trailing content. Tests are authored but must not
be described as passing until CI executes them.
