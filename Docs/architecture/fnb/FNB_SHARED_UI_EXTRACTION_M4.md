# F&B shared UI extraction — M4

## Delivered scope

Create `modules/fnb/ky_fnb_ui` as the canonical Flutter package for four
reusable F&B presentation components:

- `FnbStatusPill` — atomic status text.
- `FnbStatusBadge` — atomic icon status indicator.
- `FnbMetricChip` — atomic compact metric.
- `FnbAttentionBanner` — small composite notice built on
  `alhambra_ui`'s `AHInlineNotice`.

The former implementations are moved to this package. The old
`ky_fnb_core/lib/src/widgets/*.dart` paths now forward-export the canonical
types. The `ky_fnb_core` public barrel remains unchanged, and the core package
depends on `ky_fnb_ui` rather than directly owning these components.

## Ownership and dependency graph

```text
ky_fnb_domain
  └── Dart SDK only

ky_fnb_ui
  ├── Flutter
  └── alhambra_ui

ky_fnb_core (compatibility facade)
  ├── ky_fnb_domain
  ├── ky_fnb_ui
  └── Flutter (remaining previews / production-specific visuals)

ky_restaurant / ky_kitchen
  └── ky_fnb_core (existing compatibility surface)
```

The UI package must not depend on `ky_fnb_core`, Restaurant, Kitchen,
Production, storage, networking, state management or application shell.
Generic primitives remain in `alhambra_ui`.

## Atomic and composite component policy

Atomic components expose narrow typed presentation inputs and do not fetch
data, mutate domain state, authorize actions or own workflows. Composite
components are assembled from atoms/primitives and carry a more specific
presentation purpose. Domain-specific panels (reservation, floor, kitchen
station board, ticket detail, dispatch and recipe production) stay in their
capability owners, rather than being moved into a generic shared package.

## Deliberate exclusions

- `FnbRecipeProductionAttentionBanner` and
  `fnbRecipeProductionStatusVisuals` remain with the existing core package
  for now because they interpret Recipe/Production and Menu availability
  semantics. Their future canonical owner should be decided with the
  Production package boundary and consumer evidence, not by moving them into
  generic shared UI.
- `operating_widget_previews.dart` remains in core because it combines shared
  and recipe-production-specific previews.
- No Restaurant or Kitchen composite panels are moved.
- No generic Alhambra UI primitive is copied into F&B.

## Compatibility

- Preserve `package:ky_fnb_core/ky_fnb_core.dart`.
- Preserve existing `ky_fnb_core/lib/src/widgets/*.dart` import paths as
  forwarding exports.
- New shared F&B UI consumers should depend on `ky_fnb_ui`.
- New pure-Dart consumers should depend on `ky_fnb_domain`.
- Existing Restaurant/Kitchen consumers are not forced to migrate in this PR.

## Tests and validation

A focused widget-test suite is added to `ky_fnb_ui` for rendering, outlined
metric styling, tooltip behavior, status text and attention messaging. The
existing `ky_fnb_core` widget tests remain as compatibility coverage.

No local Flutter/Dart executable is available in the authoring environment,
so formatter, analyzer and widget tests were not run locally. CI must validate
package resolution and the new/legacy import paths.

## Reuse and ownership

The package wraps/reuses `alhambra_ui` primitives; it does not duplicate
generic design-system controls. Restaurant and Kitchen keep their own
domain-facing composite panels. Core remains a transitional facade, and
host-owned routing, data, authorization and persistence remain outside UI.
