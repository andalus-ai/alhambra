# Kitchen board focus retention M24

**Status:** implementation and focused widget coverage added; CI verification pending.

## Problem

Kitchen ticket cards are rendered from a priority-sorted queue. When a refresh
changes priority, the same ticket can move to another child position in the
Column. Without stable keys, Flutter may associate an existing stateful
focusable subtree with a different ticket or dispose the focused subtree.

Station cards have the same identity-versus-position concern when station load
ordering changes.

## Decision

- Give each ticket card a ValueKey derived from its immutable ticket ID.
- Give each station load card a ValueKey derived from its immutable station ID.
- Do not key by list index, priority, customer label or mutable display state.
- Preserve the existing selection and live-region behavior; stable keys are
  widget identity only and do not create additional announcements.

## Focus and removal policy

When an open ticket remains in the queue but changes priority, its keyed card
subtree and keyboard focus should remain attached to that ticket. If the ticket
is removed or becomes closed, its focus target no longer exists; do not
silently move focus to an unrelated ticket or force focus to another control.
Normal Flutter traversal and the host's deliberate recovery behavior remain
responsible for the next target.

## Reuse and ownership

- `ky_kitchen` owns station/ticket identity in its operational lists.
- Reuse the immutable station and ticket IDs already defined by Kitchen.
- Flutter keyed reconciliation preserves the existing focusable widget state.
- No new controller state, global focus manager, UI primitive, polling loop or
  live announcement is introduced.

## Compatibility

No public constructor, callback, domain model, controller, queue ordering,
persistence, serialization, route or action lifecycle changes. Keys are
internal widget identity metadata.

## Validation

- Added a widget test that sends a keyboard Tab to focus the first ticket,
  changes due-time priority so the tickets reorder, and asserts the exact same
  primary FocusNode remains active while the original ticket moves position.
- Existing ticket selection and priority-order tests remain in place.
- Flutter/Dart is unavailable in the authoring environment; formatter,
  analyzer and widget tests were not run locally. GitHub Actions must pass
  before merge.
