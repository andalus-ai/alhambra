# F&B Unified Design-System Extraction — M11 Menus and Overlays

## Audit scope

Reviewed shared UI components and representative menu, popup, contextual-action and overlay consumers across Restaurant, Kitchen, POS and Commerce.

## Existing shared foundation

The current `packages/alhambra_ui` public API has:
- `AlhambraDialogs.confirm` for a narrow confirmation-dialog contract.
- `SearchOverlay` for global search presentation and result selection.
- `AHInlineNotice` and shared surface primitives for inline feedback and content surfaces.

It has no generic popup-menu, contextual-menu, popover, or menu-entry composition component. Flutter Material already supplies `PopupMenuButton`, `PopupMenuItem`, `CheckedPopupMenuItem`, `PopupMenuDivider`, `MenuAnchor`, `Tooltip`, and dialog/sheet primitives.

## Consumer patterns and ownership

- **Restaurant status menu** (`RestaurantStatusMenuButton`) maps `RestaurantServiceStatus` values to status pills, disables the current value, and emits a domain status change. Keep status mapping and selection policy in Restaurant.
- **Restaurant menu sorting** (`RestaurantMenuSortButton`) and **Commerce order sorting** (`OrderSortMenu`) look similar at trigger level but use different models, labels, selection presentation, sizing and consumer contracts. Do not couple either to a shared domain enum or force a generic sort-menu API.
- **Inventory saved catalog views** (`InventoryProductCatalogSavedViewButton` and its menu entry/action helpers) coordinate a substantial capability-owned menu: saved-view selection, save/copy/rename/update/delete/default operations, availability predicates, and action dispatch. Keep the model, permission/availability predicates, menu entry construction and handlers in Inventory.
- **Saved order workspace menus** (`OrderSavedWorkspaceChipActionMenu`) include capability-specific action ordering, capabilities, asynchronous action handling and callbacks. Keep them in Order.
- **POS switch menus** (`POSSwitchAdaptiveMenuButton`, `POSSwitchPopupMenuButton`, and `buildPOSSwitchPopupMenuEntries`) are an existing reusable abstraction inside POS. They combine viewport-dependent popup-versus-compact-sheet behavior and POS-specific switch presentation. Mode, channel and runtime-pack consumers reuse it, but its breakpoint, sheet interaction and action context are not yet a domain-neutral shared contract.
- **POS experience and commerce-channel menus** derive availability, current-order constraints and switch plans before selecting an option. Those decisions remain in POS.
- **Kitchen** action menus/feedback surfaces encode ticket-specific commands and workflow state; no neutral cross-capability menu-entry contract was established by this audit.

## M11 decision

No new `AHPopupMenu`, `AHContextMenu`, `AHPopover`, menu-item DSL, or generic adaptive menu/sheet component is added.

The apparent commonality is the use of Material menu and overlay mechanics. The audited consumers do not share a sufficiently stable contract for trigger sizing, item models, selection semantics, grouping, availability, async dispatch, confirmation, adaptive sheet behavior, or lifecycle. A generic wrapper would either expose Material's API with little value or accumulate capability-specific policy.

## Reuse and extraction guidance

- Use Flutter Material menu, tooltip, dialog, and sheet primitives directly for capability-owned interactions.
- Reuse `AlhambraDialogs.confirm` for its existing simple confirmation contract and `SearchOverlay` only for global search.
- Keep menu entry models/builders, labels, icons, selected/current-state rules, action availability, authorization, destructive policy, async handlers, and navigation in the owning capability.
- Keep the POS adaptive popup/sheet abstraction inside POS until another capability demonstrates the same adaptive interaction contract without inheriting POS-specific policy.
- If future cross-capability consumers need a shared menu presentation, first identify the common immutable item model and behavior contract, then add tests for keyboard/focus, semantics, disabled/selected entries, overflow, touch targets, RTL, text scaling, and compact layouts.
- Do not extract a component solely because two files instantiate `PopupMenuButton`.

## Validation

Documentation-only architecture audit. No source code or tests changed. Source files and the `packages/alhambra_ui` public component tree were inspected on current `main`; no local Flutter test or analyzer run is claimed.
