# F&B design-system extraction — M3

## Goal

Promote repeated inline attention/feedback surface rendering into the canonical
shared UI package, while keeping F&B meaning, status resolution and actions in
their owning capability modules.

## Shared component

`packages/alhambra_ui` now owns `AHInlineNotice`, a domain-neutral inline
notice surface with:

- optional icon or custom leading widget;
- optional title, message and trailing action slot;
- theme-derived defaults and caller-supplied semantic colors;
- configurable padding, border radius, text styles and line limits;
- optional combined semantics label and live-region announcement.

It does not know about tickets, kitchen stations, menu availability,
reservations, or F&B statuses.

## F&B compositions migrated

- `FnbAttentionBanner` remains an F&B compatibility composition. It supplies
  its priority icon, status color, compact text weight and one-line default.
- `RestaurantInlineNotice` remains a Restaurant compatibility facade. Its
  existing public constructor and layout options delegate to `AHInlineNotice`.
- `KitchenTicketActionFeedbackBanner` remains the owner of ticket action
  outcome meaning, icon selection, undo and dismiss callbacks. The generic
  notice only renders the supplied copy, tone and action slot.

## Ownership rules

- `alhambra_ui` owns neutral rendering, theme integration, layout and
  accessibility mechanics.
- `ky_fnb_core` owns shared F&B domain models and F&B-specific presentation
  compositions; it must not become the dependency source for generic UI.
- `ky_kitchen` owns ticket action feedback semantics and callbacks.
- `ky_restaurant` owns Restaurant-specific notice composition and content.
- New non-F&B consumers should import `alhambra_ui` directly.
- Do not create a second notice registry, design-token engine, component
  package, or plugin host.

## Validation

Focused shared-widget and existing F&B widget tests cover rendering, action
callbacks, line limits and live-region semantics. They are authored but must
not be described as passing until CI executes them.
