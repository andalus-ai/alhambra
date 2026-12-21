# F&B Kitchen operational-board accessibility M21

## Scope

Make the station-load card's explicit screen-reader summary equivalent to the
operational information presented visually, and protect it with a mobile,
large-text widget regression test.

## Finding

`KitchenStationLoadCard` supplied an explicit parent `Semantics.label` with
station, queue/lead, status, ready count and item count. The visible card also
showed active count, late count and average-fire time. Those omitted values
were important operational context for operators navigating the board with a
screen reader.

## Change

The explicit station-load label now includes:

- station name, queue/lead context and status;
- active, late and ready ticket counts;
- item count; and
- average-fire time in minutes.

The visible layout and existing `AHStatusBadge`, `AHStatusPill` and
`AHMetricChip` composition remain unchanged. No new generic UI primitive or
package is introduced.

A widget regression test exercises a 390 logical-pixel mobile width at 2× text
scale and verifies that the explicit semantic label contains each operational
metric without a layout exception.

## Reuse and ownership

- `ky_kitchen` owns station-load meaning and the operational accessibility
  summary.
- `alhambra_ui` continues to own neutral status and metric primitives.
- Flutter's semantics and text-scaling facilities are reused directly.
- No Restaurant, Commerce, Inventory or Finance lifecycle is duplicated.

## Compatibility

No public constructor, callback, model, serialization, route, persistence or
station-load calculation changes. The change only expands the spoken
description of the existing card.

## Validation

- Source-level review performed against the existing station-load model and
  widget test fixture.
- The new widget test is committed but has not been executed locally because
  Flutter/Dart is unavailable in this environment.
- GitHub Actions must pass before merge; pending checks are not treated as
  validation success.
