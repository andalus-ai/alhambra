# F&B Unified Design-System Extraction — M10 Action Controls

## Audit scope

Reviewed the canonical `packages/alhambra_ui` button API and representative action controls in Restaurant, Kitchen, and POS.

## Existing shared foundation

`packages/alhambra_ui/lib/src/components/buttons/alhambra_button.dart` already provides `AlhambraButton` with primary, secondary/tonal, outlined, and text variants, optional leading icon, loading state, and minimum touch-target constraints. Loading disables the callback and displays progress.

This is an existing shared presentation API, not a reason to introduce a parallel button abstraction. Its current API is intentionally small and does not yet express every button contract found in the capabilities. The public barrel already exports it.

## Consumer boundaries

- **Restaurant reservation actions** (`RestaurantReservationActionBar` / `RestaurantReservationActionButton`) combine a domain action plan, primary-versus-secondary emphasis, action-specific icons, and caution styling for cancellation/no-show semantics. Keep action planning, labels, icon mapping, and caution policy in Restaurant. The underlying Material `FilledButton` / `OutlinedButton` primitives are appropriate.
- **Restaurant menu sorting** (`RestaurantMenuSortButton`) is a selection menu over `RestaurantMenuSort`, including domain descriptions and selected-state rendering. It is not a generic action button.
- **Kitchen ticket feedback** (`KitchenTicketActionFeedbackBanner`) uses compact `IconButton` controls for ticket-specific undo and dismiss callbacks inside `AHInlineNotice`. Keep those actions and their semantics in Kitchen.
- **POS quick actions** (`POSQuickButtonTile`) are configurable command tiles, not ordinary buttons. They combine POS intent, handler availability, pin/hide customization, icon resolution, density, tooltip and tile layout. Keep them in POS.
- Other POS switch/action bars and history surfaces carry workflow orchestration and must not be flattened into a generic shared button.

## M10 decision

No new `AHButton`, icon-button family, action-bar component, or command-tile primitive is added in this milestone.

Reasons:

1. A shared button already exists in `alhambra_ui`; a second API would duplicate the design-system surface.
2. The audited consumers do not share one complete behavioral contract. Their commonality is mostly the underlying Flutter Material controls.
3. Moving action semantics, authorization/availability, command execution, destructive policy, selection menus, or undo behavior into shared UI would violate the presentation-only boundary.
4. The existing `AlhambraButton` is not yet evidenced as the common implementation used by these audited consumers. A migration solely to increase adoption would add churn without improving consistency.

## Guidance

- Reuse `AlhambraButton` when its current variants, loading behavior, and icon contract fit a simple capability action.
- Use the appropriate Material control directly when the interaction is a menu, compact icon action, selection, or a domain-specific composite.
- Keep permission checks, action availability, workflow state, destructive/caution decisions, labels, icons, and callbacks in the owning capability.
- Preserve accessible labels/tooltips, disabled states, focus behavior, and touch targets when evolving capability-owned controls.
- Revisit a short-prefix `AHButton` API only when multiple real consumers demonstrate a stable contract and the migration can preserve compatibility without adding a second button system.

## Validation

Documentation-only architecture audit. No source code or tests changed. The repository was inspected through the current `main` tree and the referenced source files; no local Flutter test or analyzer run is claimed.
