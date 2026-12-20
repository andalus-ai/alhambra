# F&B design-system extraction — M7

## Goal

Strengthen the shared text-form input foundation in `packages/alhambra_ui`
without relocating form state, domain validation or workflow behavior.

## Audit findings

The shared package already had `AlhambraTextField`, but its API covered only
a small subset of Material's text-form capabilities. Commerce Inventory has a
richer `InventoryFormTextField` with autofill, formatters, focus, keyboard,
capitalization and validation support. Checkout and Product Management Pack
inputs add further domain-specific presentation and behavior.

These are not all interchangeable fields. Inventory integer validation,
Product Management Pack date/number affordances and POS/Checkout interaction
patterns remain owned by their respective capabilities.

## Shared primitive

Add `AHTextFormField` as the canonical, domain-neutral Material text-form
input. It supports caller-owned controllers or initial values, focus, labels,
hints, helper/error text, validators, formatters, keyboard and text actions,
autofill, leading/trailing widgets, sizing, read-only/disabled states and
theme-aware borders.

The caller owns controller lifecycle, validation semantics, parsing,
persistence, submission orchestration and business rules.

## Compatibility

`AlhambraTextField` remains source-compatible and delegates to
`AHTextFormField`. New shared and cross-capability consumers should use the
short `AH` prefix.

## Deliberate non-migrations

- Inventory integer and text wrappers retain their public APIs and domain
  validation. They should migrate in a follow-up after their package/dependency
  boundary is confirmed, not by adding a speculative dependency.
- Checkout retains its POS-specific visual language and stable field keys.
- Product Management Pack retains field-type dispatch, option semantics,
  date picker and number-stepper actions.
- No generic form state manager, schema engine, validation registry or
  domain-specific input type is introduced.

## Validation

Focused tests cover value/controller behavior, labels, validation, disabled
state and legacy compatibility. Tests are authored; CI must execute them
before claiming success.
