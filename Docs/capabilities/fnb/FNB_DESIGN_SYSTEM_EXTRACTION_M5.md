# F&B design-system extraction — M5

## Goal

Extract the repeated neutral filter-chip rendering into the canonical
`packages/alhambra_ui` design system while keeping filter meaning and state
inside the capability that owns each workflow.

## Audit findings

The Restaurant package already centralizes its generic option/value contract
in `RestaurantFilterChipBar<T>`, but the bar itself renders a styled Flutter
`ChoiceChip`. The Kitchen package independently repeats the same ChoiceChip
theme, count label, stadium shape, compact tap target and selection behavior.

Restaurant floor, kitchen, menu, reservation, task and activity filter bars
compose the Restaurant generic bar. Kitchen station filtering separately
derives counts from `KitchenStationBoard`. The duplicated part is the visual
chip primitive, not the filter model or filtering algorithm.

The shared UI package already has metric chips and search fields, but neither
represents a selectable filter. M5 therefore adds one focused primitive rather
than overloading a metric chip or introducing a generic filter engine.

## Shared primitive

`AHFilterChip` provides:

- selected/unselected ChoiceChip presentation;
- optional count suffix;
- theme-derived typography and surface colors with caller overrides;
- optional shape, checkmark and tap-target configuration;
- disabled behavior through a nullable selection callback.

It deliberately does not own generic filter values, localization, count
calculation, query semantics, persistence, or selection state.

## F&B migration

- `RestaurantFilterChipBar<T>` remains the source-compatible generic F&B
  adapter and now composes `AHFilterChip`.
- Restaurant floor, kitchen, menu, reservation, task and activity filters
  retain their existing enums, labels, count calculations and callbacks.
- `KitchenStationFilterBar` retains board-derived counts and the
  `FnbKitchenStationFilter` contract while using `AHFilterChip` for
  presentation.
- Workspace active-lens and command chips remain capability-specific because
  they carry clear/open actions, lens identity, icons and navigation semantics;
  they are not simple selectable filters.

## Ownership rules

- `alhambra_ui` owns neutral filter-chip rendering only.
- F&B packages own filter models, localized labels, count calculation,
  filtering/query behavior, saved preferences and workflow actions.
- New cross-capability consumers should import `alhambra_ui` directly.
- Do not create a filter registry, filter-state framework, or second design
  system for this extraction.

## Validation

Focused shared widget tests cover count rendering, selection callbacks and
disabled behavior. Existing Restaurant and Kitchen widget tests cover the
compatibility adapter and station-specific count behavior. Tests are authored;
they must not be described as passing until CI executes them.
