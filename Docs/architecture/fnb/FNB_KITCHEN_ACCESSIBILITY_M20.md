# Kitchen accessibility and text scaling M20

## Scope

This milestone tightens the Kitchen handoff checklist's accessible interaction
contract. The checklist is an operational safety workflow: an operator must
be able to identify each verification step and activate it reliably on touch
devices and with enlarged text.

## Findings and changes

- The previous checkbox was constrained to a 32×32 box and used compact
  visual density, reducing the available touch target.
- The checkbox is now allowed to use Flutter's standard padded interaction
  target (at least 48×48 logical pixels).
- Each checkbox row is wrapped in `MergeSemantics` so the control, visible
  step label and description are exposed as a coherent semantic unit.
- Existing verification callback IDs, checked state, audit records and
  serve-blocking behavior remain unchanged.

## Regression coverage

- Exercise the ticket detail checklist at a 390×844 logical viewport.
- Apply a 2× text scaler and assert the checkbox target remains at least
  48×48 logical pixels.
- Assert the merged checkbox semantics includes the corresponding step label.
- Assert no layout exception is produced.

## Reuse and ownership

- `ky_kitchen` owns handoff step meaning, verification state, audit records
  and the operator workflow.
- Flutter owns checkbox interaction and base semantics; `MergeSemantics`
  combines the existing visible label/description with that control.
- `alhambra_ui` remains the owner of neutral visual primitives; no new shared
  checkbox or vertical UI package is introduced.

## Compatibility

The public checklist constructor, callback signature, step IDs, verification
records and serve-blocking rules are unchanged.

## Validation

Widget tests were added but cannot be run locally because Flutter/Dart is not
available in this environment. GitHub Actions must confirm formatting,
analysis and widget behavior before merge.
