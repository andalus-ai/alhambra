# Restaurant Layout Palette M12

**Status:** implementation proposed in [PR #514](https://github.com/andalus-ai/alhambra/pull/514). The component catalog,
placement factory and touch-friendly palette are authored; package validation
must run in the owning Flutter workspace before merge.

## Scope

M12 adds a Restaurant-owned palette contribution to the shared
`alhambra_layout_editor` integration. It does not add a second canvas,
viewport, gesture engine, renderer registry or history implementation.

The first catalog is intentionally limited to schema-v1 kinds already
understood by the Restaurant spatial codec and M11 renderers:

- Table
- Wall
- Door
- Window
- Furniture
- Obstacle
- Label placeholder

Counters, service stations, stairs, elevators, booths, custom shapes and
reusable imported assets require explicit domain/schema/renderer support and
are not represented by pretending they are generic furniture.

## Identity and placement contract

`RestaurantLayoutComponentCatalog` describes labels, defaults and semantic
creation behavior. Dimensions are millimetres.

`RestaurantLayoutPlacementFactory` creates an atomic placement draft:

- Every placement gets a fresh editor/spatial object ID.
- A table placement additionally gets a distinct canonical Restaurant table ID.
- Default seat records receive their own IDs and reference that table.
- The spatial object links to the canonical table through `tableId`.
- Non-table objects never create table or seat records.
- ID and table-code allocation are injected by the host and checked for
  non-empty/unique values within the generated draft.

The host must merge the returned object, table and seat records into one
Restaurant draft mutation. It remains responsible for durable uniqueness,
authorization, tenant scope, code policy, persistence, revisioning and
validation. The palette must not write directly to a repository.

A visual duplicate is not a semantic table duplicate. Shared
`LayoutNode.duplicateAs` deliberately clears `domainEntityId`; a future
explicit “duplicate table” command must allocate a new table and seat identity
before linking the copied placement.

## UI integration

`RestaurantLayoutPalette` is a compact, wrapping set of touch-friendly
buttons. The host supplies:

- selected `areaId`;
- an insertion-point callback returning area-local millimetres;
- ID and table-code generators;
- a callback to receive the placement draft.

The host may place the palette in a bottom sheet on narrow screens or a side
panel on wider screens. Placement preview, drag-to-place, cancellation,
snapping and area-bound checks are follow-on interaction work; this milestone
emits a draft at the host-provided insertion point.

## Validation

Focused tests cover catalog coverage, table/node/seat identity separation,
non-table behavior, duplicate ID rejection and palette callback composition.
No formatter, analyzer, dependency resolution or Flutter test result should be
claimed until CI or the owning workspace executes them.

## Deferred

- Typed inspector and geometry commands (M13).
- Asset library, custom drawing and background/reference image management.
- Import/export and project packaging.
- Draft persistence, publishing and durable table reconciliation.
- Customer table selection and staff runtime overlays.
- Optional 3D and privacy-reviewed, non-authoritative camera observations.
