# F&B Kitchen ticket accessibility M22

## Scope

Improve the accessibility of Kitchen ticket cards and ticket-detail actions
without changing ticket lifecycle, Commerce order ownership or the visual
preview policy.

## Findings

- `KitchenTicketCard` provided an explicit parent semantics label containing
  ticket identity, stage, timing, item count and service context, but omitted
  item names, quantities, modifiers, item dietary tags and item-level notes.
  Its visual preview may intentionally show only a limited number of items, so
  screen-reader users could miss the rest of the ticket's preparation context.
- Ticket-detail action buttons used default button minimum heights below the
  48 logical-pixel target adopted for operational touch interactions.

## Changes

- Expand the ticket-card semantics summary to include every ticket item,
  quantity, modifier, supplied dietary label and item-level preparation note,
  plus the existing service context and ticket-level preparation note.
- Keep the visual item preview limit unchanged. Semantics include all items,
  including those represented visually by the overflow indicator.
- Set both primary and secondary/destructive ticket action buttons to a
  minimum height of 48 logical pixels.
- Add regression tests for a one-item visual preview with multiple ticket
  lines and dietary/preparation context, and for action targets at 390 logical
  pixels with 2× text scaling.

## Safety and interpretation

Dietary tags remain descriptive labels from the source order context. The
accessibility summary does not interpret them as complete allergen declarations,
ingredient facts, food-safety assessments or certification. It announces the
provided labels without deriving additional claims.

## Reuse and ownership

- `ky_kitchen` owns ticket presentation, preparation context and workflow
  action affordances.
- `ky_fnb_domain` continues to own shared dietary vocabulary.
- Commerce remains the owner of accepted orders and source order lines.
- `alhambra_ui` continues to own neutral visual primitives; Flutter semantics
  and Material buttons provide the interaction foundation.
- No new package, duplicate domain model or cross-capability dependency is
  introduced.

## Compatibility

No public constructor, callback, ticket lifecycle, serialization, route,
persistence or queue-priority behavior changes. The visible item-preview limit
is unchanged; only semantic completeness and button minimum height are changed.

## Validation

- Source-level review completed against current ticket, dietary-tag and
  service-context models.
- Widget regression tests are committed but have not been run locally because
  Flutter/Dart is unavailable in this environment.
- GitHub Actions must pass before merge.
