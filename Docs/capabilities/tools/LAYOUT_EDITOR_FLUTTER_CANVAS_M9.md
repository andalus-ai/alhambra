# Shared Layout Editor Flutter Canvas — M9

## Purpose

M9 adds the optional Flutter presentation layer over the framework-neutral
`alhambra_layout_core` and `alhambra_layout_editor_core` packages.

The package is generic. POS, Dashboard and Restaurant provide their own
component definitions and renderers through an editor-instance-scoped
`LayoutComponentRegistry`.

## Delivered

- New optional package: `modules/tools/layout_editor_flutter`.
- Immutable, host-scoped component renderer registry with deterministic
  duplicate-kind rejection.
- Shared 2D canvas that renders document nodes by open, namespaced kind.
- Extension renderers receive the original `LayoutNode` and selection state.
- Unknown kinds remain visible through a neutral fallback rather than being
  coerced into a known component.
- Local selection and drag-to-move interaction.
- Grid background and configurable canvas dimensions.
- A drag gesture is represented by `LayoutGesture` and committed once to
  `LayoutDocumentHistory` at gesture completion.
- Focused registry and widget tests.

## Boundaries

- No POS, Dashboard or Restaurant domain types or universal component enum.
- No direct dependency on legacy POS renderer, Riverpod or either legacy editor
  source tree.
- No durable persistence, tenant authorization, server concurrency, publishing,
  collaborative editing or realtime transport.
- No image/asset upload, asset library, backgrounds, import/export or 3D.
- The first canvas is intentionally a presentation and basic edit surface;
  viewport controls, resize handles, keyboard/accessibility command mapping,
  layers, alignment guides and richer snapping remain follow-up work.

## Coordinate and history rules

- Canvas coordinates are document world units. Restaurant adapters currently
  use millimetres; other extensions define their own document scale contract.
- The editor owns local selection and gesture drafts only.
- Local history revisions are not durable revision IDs or server concurrency
  tokens.
- Hosts own validation and persistence of resulting documents.

## Validation status

Widget and registry tests are authored. Run dependency resolution, formatting,
analysis and tests for `layout_core`, `layout_editor_core` and
`layout_editor_flutter` in the owning Flutter checkout before treating this
milestone as verified. This execution environment does not have the Flutter
SDK available.
