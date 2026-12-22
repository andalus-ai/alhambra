# F&B Unified Design-System Extraction — M7 Form-Control Boundary Audit

**Status:** Audit complete; no new form-control API or F&B migration is justified by the current source tree.  
**Base:** `main` at `88c2af39e81a8edfb7eb48cfdfa78a5e5d138ef0`.

## Objective

Determine whether F&B has repeated, domain-neutral form presentation that should be extracted into the canonical `packages/alhambra_ui` design system. This milestone is intentionally an ownership and reuse audit: it must not create a generic form framework merely to increase the number of shared components.

## Existing shared foundation

The canonical package already exports:

- `AHTextFormField` — neutral Material `TextFormField` presentation with label, hint, helper/error text, controller or initial value, focus node, callbacks, validator hook, input formatters, keyboard/text actions, autofill, icons, decoration overrides, multiline/length, obscuring, enabled/read-only and autofocus options.
- `AHSearchField` — query/search input presentation; it is not a replacement for a form field.
- `AlhambraTextField` — deprecated compatibility facade over `AHTextFormField`.

The existing `AHTextFormField` tests cover label/hint rendering, controller/change forwarding, validation hook, disabled state, and legacy facade compatibility. The package instructions already direct new neutral text-form consumers to `AHTextFormField`.

## F&B audit result

The current `modules/fnb/**` Dart source tree contains no general-purpose form field, dropdown field, date/time picker, quantity input, or form-layout widget that is a candidate for shared extraction. The only field-like F&B widget identified by the path audit is `RestaurantSearchField`, which is correctly a search-specific compatibility facade over `AHSearchField`, not a general form control.

Therefore this milestone does **not** add an `AHTextFormField` duplicate, move a nonexistent F&B form control, or add a generic field registry.

## Adjacent capability ownership

The Commerce inventory and product areas contain substantial form compositions (branch identity/governance/contact fields, warehouse forms, stock creation/adjustment/transfer forms, product editor fields and dynamic attribute inputs). Their composition, controller bundles, field IDs, quantity semantics, domain constraints, and dynamic attribute behavior belong to those capabilities. They should adopt the existing `AHTextFormField` selectively where a concrete text input matches its contract; they are not evidence for moving those workflows into `alhambra_ui`.

## Ownership rules

| Concern | Owner |
| --- | --- |
| Neutral text input decoration and Material text-form presentation | `alhambra_ui` |
| Search query presentation | `alhambra_ui` via `AHSearchField` |
| Controllers, focus lifecycle, parsing and persistence | Consumer capability |
| Required/unique/business validation and cross-field rules | Consumer capability/domain |
| Quantity units, stock constraints and numeric business semantics | Owning capability |
| Date/time selection, locale/calendar policy and business date rules | Owning capability unless multiple consumers prove a neutral picker contract |
| Dropdown option sources, authorization and dependent-field behavior | Consumer capability |
| Form composition, sectioning, draft/save workflow and submission | Consumer capability |

## Decision and exit criteria

- Keep `AHTextFormField` as the single shared neutral text-form primitive.
- Keep `AlhambraTextField` as a deprecated compatibility facade; do not add new consumers.
- Keep `AHSearchField` separate because search query behavior and clear affordance differ from form validation/submission.
- Do not add generic `AHDropdownField`, `AHDatePickerField`, `AHQuantityField`, or form-state/validation engines without at least two real consumers and an audited common contract.
- A future extraction should include a real consumer migration, public API tests, accessibility/keyboard coverage, theme coverage and mobile-first constraints. Keep domain validation and workflow outside the shared package.

## Validation

This milestone is a source-tree and API audit plus documentation. No Flutter tests or analyzer runs are claimed. Existing `AHTextFormField` tests are present in `packages/alhambra_ui/test/ah_text_form_field_test.dart`.
