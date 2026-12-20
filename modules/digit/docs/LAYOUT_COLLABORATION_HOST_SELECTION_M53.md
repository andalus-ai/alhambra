# Layout collaboration host selection and consumer audit (M53)

**Status:** host-selection audit; no production adapter or persistence schema is introduced.  
**Audited base:** `main` at `8d503f6c70d42247e6cc20a00b551e8d4b8c07b2`.  
**Scope:** Restaurant spatial ownership, Kaysir route composition, current database/identity/outbox packages and layout collaboration ports.

## Decision

Select `modules/fnb/ky_restaurant` as the **canonical Restaurant spatial-domain owner**. Do not select it, or the thin `modules/fnb/restaurant` route wrapper, as the durable collaboration host yet.

The repository contains the domain model, codec, editor adapter and in-memory command service, but it does not contain a traced production save path for a `RestaurantSpatialDocument`. The only concrete Kaysir persistence integration found in the Restaurant wrapper stores workspace display preferences. Its imported `package:kaysir/services/local_database/local_storage_service.dart` implementation is not present in this repository tree, and the wrapper deliberately suppresses read/write/initialization errors. That is not evidence of a durable layout repository.

The generic SQLite adapters demonstrate that Alhambra has reusable transaction primitives, but no Restaurant-owned schema, migration, tenant binding, asset repository, durable lease/idempotency records or layout outbox is wired to them. The first collaboration adapter therefore remains blocked on identifying the real application host and its persistence owner.

## Consumer and ownership trace

### Canonical spatial domain: `modules/fnb/ky_restaurant`

The package owns:

- `lib/src/spatial/restaurant_spatial_models.dart`: venue, floor, area, table, seat, spatial-object and revision identities; millimetre geometry; schema version 1; structural validation.
- `lib/src/spatial/restaurant_spatial_codec.dart`: strict versioned JSON encode/decode. This is a codec, not storage.
- `lib/src/spatial/restaurant_spatial_command_service.dart`: immutable draft commands, revision checks and instance-local idempotent replay. Its own README describes it as an in-memory domain helper.
- `lib/src/spatial/restaurant_layout_document_adapter.dart`: projects one Restaurant area into the shared layout editor model and converts edited nodes back to Restaurant placement drafts.
- `lib/src/spatial/restaurant_layout_editor_canvas.dart` and the Restaurant palette/inspector/validator: domain-specific editor presentation and validation.

This is the correct domain owner for Restaurant spatial rules. It should remain independent of a particular database, broker or application service locator.

### Application composition: `modules/fnb/restaurant`

The repository contains a small legacy Kaysir composition layer:

- `restaurant_features.dart` registers Restaurant routes and creates `RestaurantWorkspaceRouteScreen`.
- `restaurant_workspace_route_screen.dart` restores and autosaves workspace preferences.
- `restaurant_workspace_preferences_repository.dart` calls `LocalDBService.getPreference/savePreference` with key `restaurant.workspace_preferences.v1`.

This proves that the legacy Kaysir layer composes the Restaurant workspace UI and a local preference store. It does **not** prove that it owns floor-plan persistence, tenant/workspace authorization or a transaction boundary for spatial publication.

The local preference adapter catches initialization/read/write failures and returns defaults or success-shaped completion. It must not be reused as a collaboration store or used as evidence that persistence failures are observable/recoverable. The imported `kaysir` package implementation is outside the audited repository tree, so its database path, transaction semantics, migrations and identity integration cannot be verified here.

### Operating snapshot path

`RestaurantSnapshotRepository` exposes only `fetchSnapshot()`. The workspace controller mutates an in-memory operating snapshot and maintains local undo/activity state. No spatial-document save method or durable repository is exposed through this operating snapshot path. Do not conflate workspace preferences, operating snapshots and the spatial layout aggregate.

## Reuse audit: existing infrastructure

| Existing owner | Verified capability | M53 decision |
|---|---|---|
| `alhambra_layout_core` | Platform-neutral document/asset-reference models and codecs | Reuse as editor document contract; not persistence |
| `ky_restaurant` spatial package | Restaurant semantic model, codec, draft commands, validation and editor adapter | Canonical Restaurant spatial-domain owner |
| `alhambra_data` | Generic database and transaction interfaces | Reuse only through a host-owned repository; interface alone is not a durable adapter |
| `alhambra_data_sqlite` | SQLite implementation with `BEGIN IMMEDIATE`, commit/rollback and per-instance operation serialization | Technically useful primitive; no Restaurant schema or host composition found |
| `alhambra_data_sqflite` | Flutter SQLite adapter, scoped transaction handle and host-supplied create/upgrade callbacks | Technically useful primitive; no Restaurant schema or host composition found |
| `alhambra_identity` | Organization/membership repository contracts; inspected implementations are in-memory | No verified durable actor/tenant authorization path for Restaurant layout writes |
| `alhambra_numou` | Tenant context and selection abstractions | No verified propagation into Restaurant spatial persistence or collaboration |
| POS outbox packages | POS order-save outbox domain and Sembast adapter | Do not reuse POS-specific records, keys or lifecycle |
| Plugin revocation outbox | Plugin-revocation audit/delivery contracts | Different aggregate and lifecycle; not a generic application outbox |
| Plugin runtime layout persistence | Workbench/plugin layout state persistence | Different layout domain; not Restaurant floor-plan persistence |

The presence of a transaction API does not establish the required aggregate transaction. The presence of tenant-context types does not prove that trusted scope is enforced on this write path. The presence of an outbox in another capability does not authorize reusing its domain records.

## Required host decision

Before M54 implementation, name the actual deployed application host and provide/locate its code path for all of the following:

1. Authenticated actor and trusted tenant/workspace resolution, including membership/policy enforcement for a venue.
2. The command/API entry point that saves or publishes a Restaurant spatial document.
3. Durable Restaurant document/revision storage and its migration owner.
4. Immutable asset metadata/binary repository and authorization boundary.
5. Database engine, transaction implementation, connection lifecycle and supported concurrency model.
6. Durable lease/fencing state and idempotency records scoped to tenant + venue/document.
7. Sequenced event and durable outbox owner, including relay/retry semantics.
8. Offline editing, conflict recovery, backup/restore and integration-test environment.

If the production host is the Kaysir application, its actual repository/module and the implementation behind the `kaysir` import must be available for this trace. Do not infer these semantics from the thin wrapper in this repository.

## M54 implementation gate

Once the host is identified, add one host integration PR that:

- Reuses the Restaurant spatial domain and collaboration contracts without moving business rules into the adapter.
- Reuses the host's actual database, trusted identity, asset repository and outbox where their transaction guarantees satisfy the contract.
- Defines schema/migrations and tenant/document-scoped uniqueness constraints.
- Executes lease/fencing, expected revision, immutable asset metadata, idempotency result, event sequence and outbox insertion atomically (or documents and proves an equivalent recoverable protocol).
- Binds the existing M48 replay/live, M49 lease and M50/M51 publication conformance fixtures to the real adapter.
- Adds rollback-at-each-write-stage, independent-connection races, restart/retry, tenant isolation, replay consistency and outbox crash-recovery tests against the supported database engine.
- Reports exact formatter, analyzer, test and CI results.

## Explicit non-goals

- No second Restaurant spatial model or parallel layout persistence package.
- No database or broker dependency in `alhambra_layout_collaboration`.
- No use of workspace preferences as layout storage.
- No use of POS/plugin outbox entities as a generic outbox.
- No claim of durable fencing or multi-tenant safety from in-memory conformance fakes.
- No guessed host, schema, migration or transaction guarantees.

## Outcome

M53 establishes the domain owner but does not establish the durable application host. This is an evidence-based stop at the host boundary, not a reason to fabricate an adapter. The next implementation should begin only when the actual host persistence and identity paths are inspectable.
