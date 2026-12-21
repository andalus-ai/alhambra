# Kitchen board focus order and semantic navigation M23

**Status:** implementation and focused widget coverage added; CI verification pending.

## Problem and decision

The responsive board uses a side-by-side station pane and ticket pane on wide
screens, then stacks those panes on compact screens. Relying only on spatial
focus traversal in a two-column layout can make keyboard traversal less
predictable as controls are added or their vertical positions change.

Keep the existing screen and pane compositions. Establish each pane as an
independent FocusTraversalGroup, preserving station operations before
ticket operations in the widget tree on both layouts. Mark the major Stations
and ticket-scope titles as semantic headers.

## Announcement policy

- Station and ticket cards already expose selected state through Flutter
  semantics; retain that state rather than duplicating it with announcements.
- The existing ticket-action feedback banner is the live region for discrete
  action outcomes.
- Do not make the board, queue counts, timing labels or routine controller
  rebuilds live regions. Periodic queue refreshes and elapsed-time updates
  would otherwise create noisy, repeated announcements.
- Selection remains discoverable when navigating to the selected card/header;
  this milestone does not add automatic focus stealing or unsolicited
  selection announcements.

## Reuse and ownership

- ky_kitchen owns station/ticket pane order and Kitchen-specific semantic
  headings.
- Flutter's FocusTraversalGroup and Semantics(header: true) provide the
  navigation and accessibility primitives.
- Existing selected-state semantics on station/ticket cards and the existing
  AHInlineNotice-backed action feedback live region are reused.
- No new UI atom, package, controller state, domain event or polling mechanism
  is introduced.

## Compatibility

No public constructor, callback, controller, queue, persistence, serialization,
route or action lifecycle changes. The responsive breakpoint and visual layout
remain unchanged.

## Validation

- Added a widget test asserting two pane traversal groups and semantic header
  flags for the Stations and ticket-scope headings.
- Existing responsive coverage remains the mobile (390px), tablet (800px) and
  desktop (1440px) layout regression suite.
- Flutter/Dart is unavailable in the authoring environment; formatting,
  analyzer and widget tests were not run locally. GitHub Actions must pass
  before merge.
