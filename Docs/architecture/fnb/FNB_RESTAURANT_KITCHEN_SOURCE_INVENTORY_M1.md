# F&B Restaurant and Kitchen source/dependency inventory — M1

## Decision

**Do not create or move packages in this milestone.** The repository already has useful capability seams, but the public barrels, shared-core dependency closure and legacy consumers are not yet sufficiently isolated for a safe bulk extraction.

M1 records the source inventory, package dependency graph, public API surface, candidate atomic slices, compatibility risks and the gates for M2. It is a source-level audit of the current `main` tree; it is not proof that every external consumer or persisted representation has been found.

## Inventory snapshot

Counts below are Dart files in the repository tree at the M1 audit commit. Library counts include the package barrel; test counts include all package test Dart files.

| Package | Library Dart files | Test Dart files | Current role |
|---|---:|---:|---|
| `ky_fnb_core` | 39 | 11 | Shared F&B models plus Flutter widgets |
| `ky_restaurant` | 310 | 105 | Restaurant composite workspace, domain helpers, spatial editor integration and UI |
| `ky_kitchen` | 83 | 37 | Kitchen ticket/board workflows, UI and retained legacy/prototype files |
| `ky_restaurant_kitchen` | 3 | 1 | Optional Restaurant-to-Kitchen context/link contracts |
| `ky_kitchen_sqlite` | 2 | 1 | Optional SQLite dispatch/outbox adapter |
| `ky_kitchen_network` | 2 | 1 | Optional SSE wake-up adapter |
| `ky_fnb_production` | 6 | 3 | Optional production/recipe and Inventory-facing contracts |

Counts are inventory aids, not quality scores or a reason to split a package.

## Confirmed package dependency graph

Dependencies are read from the current package manifests:

```text
ky_fnb_core
  └── alhambra_ui (Flutter)

ky_restaurant
  ├── ky_fnb_core
  ├── alhambra_ui
  ├── alhambra_layout_core
  └── alhambra_layout_editor

ky_kitchen
  ├── ky_fnb_core
  └── alhambra_ui

ky_restaurant_kitchen
  └── ky_fnb_core

ky_kitchen_sqlite
  ├── ky_kitchen
  ├── ky_fnb_core
  └── sqlite3

ky_kitchen_network
  ├── ky_kitchen
  └── alhambra_network
```

The manifests confirm that Restaurant and Kitchen do not depend on each other. The integration package remains a neutral shared-core consumer. SQLite and network transport are optional adapters rather than dependencies of the Kitchen package.

Important limitation: `ky_fnb_core` currently depends on Flutter and `alhambra_ui`; therefore the present core package is **not** a pure-Dart domain foundation. Moving a Kitchen or Restaurant model that imports the core barrel would carry a Flutter dependency into the proposed domain package unless its dependency closure is first separated.

## Public API and source shape

### `ky_fnb_core`

The public barrel exports shared service context/status/alerts, dietary tags, station vocabulary and pressure signals, menu and recipe models, attention signals, plus Flutter widgets such as `FnbStatusPill`, `FnbStatusBadge`, `FnbMetricChip` and attention/production banners.

Disposition:
- **Keep:** genuinely cross-F&B vocabulary and cross-surface read models.
- **Candidate for M2:** split Flutter-free domain contracts from widget exports only after auditing every exported model's import closure and consumers.
- **Do not:** turn this package into a catch-all for Restaurant, Kitchen, storage or application state.

### `ky_restaurant`

The public barrel is broad: controllers, immutable models, snapshot repositories, route metadata, workflow/presentation services, a large widget set and spatial layout/editor contracts. It also contains a small `lib/restaurant/` workspace preferences/route layer and a `legacy/` directory.

Confirmed feature groupings include:
- reservation lifecycle and status transition policy;
- floor, seating and service-session presentation;
- menu catalog and menu signal projections;
- workspace composition, filters, preferences and command coordination;
- QR reservation intake/session/scan helpers;
- spatial venue/floor/table/seat contracts and editor adapters.

Disposition:
- **Keep composite facade:** `ky_restaurant` remains the compatibility and composition package during extraction.
- **Candidate atomic domain slice:** reservation status/action policy and immutable reservation workflow values, after proving their import closure is Flutter-free and checking public export/consumer compatibility.
- **Candidate UI atoms:** small reusable presentation pieces should be identified from actual widget dependencies and Alhambra UI reuse, not by filename alone.
- **Keep in Restaurant:** venue/table/seat semantics and reservation lifecycle; generic editor mechanics remain in shared layout packages.
- **Freeze pending trace:** `legacy/`, duplicate `lib/restaurant/` and `lib/src/` surfaces, routes, workspace preferences and spatial serialized documents.

### `ky_kitchen`

The package contains a newer `lib/src/` architecture (ticket, dispatch, revision, transition, sync, controllers, screens and widgets) alongside older root-level models, screens, providers and prototype files. The README explicitly identifies `lib/models/order.dart` as a legacy sale-shaped compatibility API.

The public barrel exports a broad set of `src/` models, controllers, screens and widgets. That means moving internals without preserving the barrel would be a public API break even if package-internal imports were updated.

Disposition:
- **Keep composite facade:** `ky_kitchen` remains the public Kitchen capability and composition package.
- **Candidate atomic domain slice:** ticket transition/action policy and immutable ticket values, but only after decoupling the shared-core Flutter dependency and tracing serialization, persistence adapters and barrel consumers.
- **Candidate UI atoms:** station filter, ticket card, queue list and action feedback surfaces are reusable UI candidates; test their dependency closure before extraction.
- **Keep optional:** `ky_kitchen_sqlite` and `ky_kitchen_network` stay separate.
- **Freeze pending trace:** legacy sale-shaped order, root-level screens/providers/models, generated or serialized compatibility and any prototype routes.

### Integration and production packages

- `ky_restaurant_kitchen` already has the correct narrow shape: it depends only on shared F&B context and owns correlation/link contracts, not either side's UI or persistence.
- `ky_kitchen_sqlite` owns the concrete SQLite adapter implementation; the host still owns database lifecycle, trusted scope, access control, encryption and backup.
- `ky_kitchen_network` owns the optional SSE wake-up adapter; transport/auth lifecycle and reconnect policy remain host-owned.
- `ky_fnb_production` remains an optional production capability. Recipe/production demand must not become a second Inventory ledger.

## Atomic versus composite classification

| Level | Examples from current source | M1 disposition |
|---|---|---|
| Atomic domain | Dietary tag, service context, ticket stage/action, reservation transition | Separate only when dependency closure and ownership are proven |
| Atomic UI | Status pill/badge, metric chip, station filter, ticket card | Reuse existing Alhambra UI primitives; extract only where independently reusable |
| Composite capability UI | Reservation panel, floor panel, kitchen station board, ticket detail panel | Keep assembled in Restaurant/Kitchen composite packages initially |
| Application composition | Restaurant workspace, Kitchen Board, POS, cloud kitchen | Host chooses and composes; not a new mandatory F&B shell |
| Adapter | SQLite persistence, SSE wake-up, future hardware/service adapters | Keep optional and host-injected |

A composite may depend on atomic components, but atomic packages must not import composite screens or application shells. Restaurant and Kitchen must not acquire mutual dependencies.

## Initial extraction candidates and gates

1. **Shared-core domain/presentation seam (prerequisite).** Inventory every `ky_fnb_core` export and transitive import. Move no models until a pure-Dart dependency closure can be established without pulling `alhambra_ui` or Flutter into the domain layer.
2. **Kitchen ticket domain.** Evaluate `KitchenTicketStage`, ticket values, action/transition policy and dispatch/revision contracts. Preserve state-version, revision, idempotency and audit semantics. Verify SQLite adapter and all public barrel consumers.
3. **Restaurant reservation domain.** Evaluate reservation status/action/transition policy and immutable reservation values. Keep guest identity, contact master data and table allocation authority in their canonical owners/host contracts.
4. **UI atoms.** Map current F&B widgets onto existing Alhambra UI atoms first. Extract only a cohesive group with a clear independent consumer and no app-shell/provider coupling.
5. **Composite cleanup.** Recompose Restaurant/Kitchen panels from atoms after compatibility facades and focused tests exist; do not turn every panel into a package.

M2 should start with the dependency-closure and consumer trace for the shared-core seam and the two domain candidates. It should not create both domain packages by symmetry.

## Compatibility and unknowns

This audit confirms current manifests, package barrels, source directories, README statements and test-file presence. It does **not** yet prove:
- every in-repository, generated, example, app or external package import of the public APIs;
- all route registrations, deep links, provider/DI bindings or plugin contributions;
- all JSON codecs, persisted preference keys, SQLite schema fields, migration history or external serialized payloads;
- whether all legacy root-level Kitchen files are unreachable from downstream apps;
- whether current widget implementations can be replaced by existing Alhambra UI atoms without visual/behavioral regressions.

Before any source move, M2/M3 must trace imports/exports/parts/manifests, route/provider/plugin registration, serialized keys and migration paths, test/example/app consumers and public API use. Keep forwarding exports and adapters until the evidence is complete.

## Reuse and ownership

- Commerce owns product identity, catalog, cart, checkout, POS and accepted order lifecycle.
- Payment owns payment outcomes; Inventory owns stock, reservations and movements; Finance owns accounting truth.
- Customer/Identity own master identity; Workforce owns staff identity and lifecycle.
- Restaurant owns venue service, floor, tables, seating and reservation workflow.
- Kitchen owns preparation tickets, stations, firing, pacing and handoffs.
- F&B Core owns only shared F&B vocabulary and cross-surface contracts.
- Host owns trusted scope, authorization, routing, plugin activation, persistence lifecycle and concrete service adapters.
- Shared layout/editor packages own generic editor mechanics; Restaurant owns venue-specific spatial meaning.

## Validation and acceptance

This milestone changes documentation only. No Dart source, package manifest, route, API or serialized format is changed. The repository's CI remains the required validation for the documentation and architecture guardrails. No local Flutter/Dart test result is claimed by this audit.

M1 is complete when this inventory is reviewed. M2 is accepted only with a dependency graph, import/consumer trace, public API compatibility plan and explicit Keep/Canonicalize/Migrate/Forward/Freeze/Retire disposition for each candidate.
