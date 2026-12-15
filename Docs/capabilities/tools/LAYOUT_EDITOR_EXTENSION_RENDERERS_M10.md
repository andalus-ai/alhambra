# Layout Editor Extension Renderer Registry — M10

## Purpose

M10 makes the shared Flutter canvas extensible without introducing vertical
domain knowledge into the editor package.

The existing `alhambra_layout_editor` package remains the single Flutter canvas.
This milestone does not create another builder or another Flutter package.

## Delivered

- Adds immutable `LayoutComponentRegistry`, scoped to one editor instance.
- Adds `LayoutComponentRenderer` definitions keyed by open, namespaced kind
  strings such as `restaurant.table`.
- Lets an extension paint its own node using the original `LayoutNode`,
  world-space bounds, selected state and current viewport scale.
- Rejects blank and duplicate component kinds deterministically.
- Keeps the generic fallback painter for kinds without a registered renderer.
- Adds registry and widget tests for duplicate rejection and extension dispatch.
- Documents extension ownership and updates tooling agent rules.

## Ownership

- Restaurant owns the renderer for restaurant tables, seats, walls, doors,
  windows, furniture and service stations.
- POS owns its catalog/layout renderers.
- Dashboard owns widget/chart renderers and continues to use Tenun for charts.
- The host creates a registry for each editor instance and passes it to the
  shared canvas.
- No global mutable registry, universal enum or domain-specific switch is
  introduced.

## Boundaries

The renderer registry is a paint contribution only. It does not yet provide
component palette registration, property inspectors, placement validation,
commands, layer management, asset lifecycle, import/export or persistence.
Those capabilities remain separate follow-up milestones.

Renderer callbacks are synchronous paint functions. They must not mutate
documents, retain the supplied canvas, perform I/O or trigger state changes.
Hosts remain responsible for authorization, tenant scope, durable revisions,
save/publish and concurrency.

## Validation status

Focused tests are authored. Flutter formatting, dependency resolution,
analysis and tests must run in the owning Flutter checkout; no local Flutter
SDK is available in this execution environment.
