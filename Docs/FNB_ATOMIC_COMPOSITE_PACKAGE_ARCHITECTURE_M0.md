# F&B Atomic and Composite Package Architecture (M0)

## Decision

Restaurant and Kitchen remain independently selectable capabilities. Their current packages are compatibility-preserving composite packages; they are not the only reusable layer and must not become mandatory dependencies for unrelated products.

Use three composition levels:

1. **Atomic building blocks** — the smallest cohesive public unit with one responsibility. Examples include immutable domain values, transition policies, typed ports, status/metric primitives, ticket cards, reservation action controls and station filters.
2. **Composite capability components** — cohesive workflows assembled from atomic building blocks. Examples include a reservation panel, floor panel, kitchen station board, ticket detail panel, dispatch panel and menu catalog panel.
3. **Application compositions** — optional screens/workspaces that assemble composites for a product. Examples include Restaurant Workspace, Kitchen Board, Restaurant POS, cloud-kitchen operations and catering operations.

Adapters are orthogonal: persistence, network transport, hardware, and cross-capability bridges are separate optional packages. They are not a fourth UI composition layer.

## Current package baseline

| Package | Current responsibility | Target role |
|---|---|---|
| ky_fnb_core | Shared F&B vocabulary and compatibility widgets | Shared F&B contracts; progressively separate pure domain from presentation |
| ky_restaurant | Restaurant models, controllers, services, widgets, spatial editor integration and workspace screen | Restaurant composite/UI facade during migration |
| ky_kitchen | Kitchen tickets, dispatch/revision/sync contracts, controllers, widgets and board screens | Kitchen composite/UI facade during migration |
| ky_restaurant_kitchen | Restaurant-to-Kitchen context and ticket-link contracts | Optional integration bridge; neither capability depends on the other's UI |
| ky_kitchen_sqlite | Durable Kitchen dispatch/ticket/outbox adapter | Optional persistence adapter |
| ky_kitchen_network | Kitchen wake-up adapter over shared network contracts | Optional network adapter |
| ky_fnb_production | Recipe/production planning and Inventory-facing ports | Optional production capability |
| legacy folders | Historical and compatibility sources | Trace and migrate only with consumer and persistence evidence |

The current package boundaries are useful, but the Restaurant and Kitchen packages still combine multiple layers. Package names alone do not prove atomicity, plugin readiness or independent adoption.

## Target package map

The following are target seams, not an instruction to create every package immediately:

| Layer | Restaurant | Kitchen | Rules |
|---|---|---|---|
| Atomic domain | ky_restaurant_domain | ky_kitchen_domain | Pure Dart where possible; immutable models, policies, ports and serialization contracts only |
| Atomic UI | ky_restaurant_ui | ky_kitchen_ui | Flutter presentation primitives; no persistence, auth, router or service locator |
| Composite capability | ky_restaurant | ky_kitchen | Panels, controllers and capability workflows composed from atomic packages |
| Optional adapters | restaurant-specific adapters only when justified | ky_kitchen_sqlite, ky_kitchen_network | Implement public ports; never become mandatory dependencies of domain packages |
| Cross-capability bridge | ky_restaurant_kitchen | same bridge | Context/correlation only; depend on neutral contracts, never on the other capability's UI |

Do not split a package just because a directory exists or a file has many lines. Create a target package only when the dependency graph, reuse case, test isolation, release lifecycle or independent adoption justifies it.

## Atomic versus composite UI

Atomic components should be independently useful and have narrow typed inputs/callbacks. Examples:
- status pill, metric chip, icon badge, filter chip and empty-state primitive;
- reservation status timeline, action confirmation control and QR feedback notice;
- station pressure indicator, ticket card, station filter and handoff checklist;
- pure policies such as reservation transition planning and kitchen ticket transition planning.

Composite components own the arrangement and interaction of several atoms for one workflow. Examples:
- reservation panel = reservation list + filters + timeline + action bar + feedback;
- floor panel = zone cards + occupancy/pressure summaries + seating actions;
- kitchen station panel = station summary + ticket queue + pressure callout + filters;
- kitchen dispatch panel = dispatch summary + acceptance state + operator feedback;
- Restaurant Workspace and Kitchen Board are application-level compositions, not atomic widgets.

Prefer alhambra_ui for generic controls and visual primitives. F&B packages own domain meaning and F&B-specific composition. Do not copy generic buttons, badges, forms, tables or charts into F&B.

## Dependency direction

Allowed direction:

```text
alhambra_ui / shared Alhambra primitives
             ↑
       F&B atomic UI
             ↑
Restaurant/Kitchen composite UI
             ↑
      host application shell

shared F&B domain contracts
       ↑             ↑
Restaurant domain  Kitchen domain
       ↑             ↑
   capability composites

host adapters ── implement capability ports
restaurant-kitchen bridge ── neutral context/correlation contracts
```

More precisely:
- Restaurant must not import Kitchen private implementation or Kitchen UI.
- Kitchen must not import Restaurant private implementation or Restaurant UI.
- The bridge must not make either capability depend on the other's UI package.
- Domain packages must not depend on Flutter, SQLite, Dio, routing, plugin runtime or application shells.
- UI packages may depend on domain contracts and alhambra_ui; they must not own persistence or authorization.
- Composite packages may depend on their own atomic packages and shared capability contracts.
- Hosts inject trusted tenant/workspace/principal scope, repositories, command ports, routing and lifecycle.
- Adapter packages implement public ports and remain optional.

## Extraction sequence

### M0 — architecture contract
- Establish atomic/composite/application/adapter vocabulary.
- Record existing package responsibilities and dependency direction.
- Keep all current public barrels, paths, routes and serialized formats unchanged.
- No source moves in this milestone.

### M1 — source and dependency inventory
For both ky_restaurant and ky_kitchen, classify every public export and source file as domain model/policy/port; atomic UI; composite UI; controller/application coordinator; adapter/integration; demo/preview/test fixture; or legacy compatibility.

Inspect package imports, public exports, part directives, manifests, generated files, tests, app consumers, routes, provider registrations and persisted formats. Identify Flutter imports in model/service paths and generic UI duplicated with alhambra_ui.

### M2 — extract domain atoms
Create pure-Dart domain packages only for code proven Flutter-independent and independently reusable. Move one cohesive slice at a time, add forwarding exports from existing packages, and preserve serialized behavior. Do not create duplicate model definitions or alias chains that hide ownership.

Candidate first slices must be selected from the inventory, not assumed from filenames. Kitchen ticket transition/revision policies and Restaurant reservation transition policies are candidates, subject to import and consumer tracing.

### M3 — extract UI atoms
Move genuinely reusable F&B-specific atoms into optional Flutter UI packages. Reuse alhambra_ui for generic controls. Keep presentation atoms stateless or controlled where practical; host owns data loading, authorization and persistence.

### M4 — compose workflow components
Refactor reservation, floor, menu and kitchen station/ticket panels to consume atomic APIs. Keep composite components cohesive and domain-specific. Avoid one generic mega-widget with dozens of unrelated flags.

### M5 — application composition and compatibility
Keep workspace/board screens as optional application compositions. Provide explicit composition entrypoints and host contribution metadata where required. Migrate consumers gradually; preserve old imports as forwarding exports until downstream and persisted-data checks pass.

### M6 — plugin readiness
Only after package extraction, verify plugin metadata, activation/deactivation, capability declarations, host contribution points, tenant-scoped ports, platform support and lifecycle disposal. A Dart package is reusable without being an independently installable runtime plugin; do not conflate these claims.

## Required acceptance gates
- Package dependency graph is acyclic and architecture guardrails remain enabled.
- Domain packages are Flutter-free and have standalone Dart tests.
- UI atoms and composites have Flutter widget tests and responsive behavior for mobile first, then desktop/web.
- Existing Restaurant/Kitchen public imports continue to compile through compatibility exports.
- Existing routes, provider registrations, serialized preferences, QR/reservation records, spatial layout documents and Kitchen ticket persistence remain compatible.
- Host-supplied loading, empty, stale, error, retry and unsupported states are covered.
- Tenant/workspace scope and authorization remain host-owned and cannot be supplied by UI DTOs.
- No duplicated Commerce order, Payment, Inventory ledger, Finance ledger, Customer/Identity master or Workforce identity is introduced.
- Every extraction PR records the consumers inspected, migration/rollback plan, tests run and remaining unknowns.

## Non-goals
- No mass package split or file move based on naming alone.
- No new Restaurant order, cashier, payment, customer or stock system.
- No new Kitchen sales-order model; preparation tickets remain distinct from Commerce orders.
- No mandatory Restaurant dependency for Kitchen display or cloud-kitchen deployments.
- No mandatory Kitchen dependency for reservation/floor-only products.
- No assumption that all hosts need the default workspace or board UI.