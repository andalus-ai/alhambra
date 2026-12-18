# Project Module Contributor Rules

These rules apply to `modules/project/**` and supplement the repository root `AGENTS.md`.

## Ownership

- Project modules are optional, downstream feature plugins for Alhambra. They do not define or extend Alhambra's generic plugin lifecycle.
- Reuse `AlhambraPlugin`, `PluginMetadata`, `PluginContext`, existing contribution registrars, `PluginPackageManifest` and the existing plugin runtime.
- Never add a Project-specific plugin manager, registry, manifest schema, navigation framework or lifecycle coordinator.
- Keep project business logic out of `alhambra_core`, `alhambra_ui`, `alhambra_plugin_api` and other neutral foundation packages.

## Domain boundaries

- `ky_project_core` owns neutral project contracts and stable project value types.
- Project Management owns project lifecycle/portfolio/governance workflows.
- Gantt owns schedule visualization and planning interaction; Scrumboard owns board/sprint interaction.
- Dashboard owns projections only. Proposal and Meeting retain their own lifecycles and link to projects through stable references.
- Construction-specific BOQ, quantity and construction-budget semantics stay in the construction vertical.
- Workspace, identity, authorization, generic files, generic work management and finance/accounting are shared or external ownership boundaries, not duplicated project-owned infrastructure.

## Dependency and plugin rules

- Dependency direction is host -> optional project plugin -> Alhambra public contracts.
- Inject query/command ports through constructors. Do not import the transitional `alhambra/` app, use global service locators or depend on app-global Riverpod state.
- Keep read ports separate from command ports; pass immutable read models across plugin boundaries.
- Host adapters establish trusted principal, tenant and workspace scope. UI visibility and capability availability are not authorization.
- Use namespaced stable plugin/capability IDs. Search for collisions before introducing IDs.
- Compose only compiled plugin implementations; never imply arbitrary downloaded Dart code can execute.
- Activation owns registration; deactivation must clean up plugin-owned contributions/resources.

## Legacy application extraction

- Keep reusable Project domain contracts and policy separate from host routes, Riverpod application state, demo fixtures, widgets and concrete persistence adapters.
- A package may contain transitional legacy files, but do not expose them through the reusable public barrel or claim the package is host-independent while those files still require private app dependencies.
- Before moving a screen/provider/service, trace all repository imports, route registrations, tests, serialization and public exports. A failed code-search query is not proof that a symbol has no consumers.
- Prefer a separately composed UI integration package or host-owned UI layer for app-specific screens and state. Do not introduce a second plugin manager or runtime.
- Do not add Kaysir or another application package as a runtime dependency merely to silence the architecture guard. Put concrete adapters in the host and inject narrow ports.
- Preserve persisted keys, JSON fields, enum names and workflow behavior; use compatibility adapters and a deprecation window before removing used APIs.

## Consolidation safety

- Similar names are audit candidates, not proof of duplicate behavior.
- Before deleting/moving a model or service, trace serialization, persistence, call sites, tests and public exports.
- Preserve compatibility with adapters and a documented deprecation window where needed.
- Avoid splitting packages solely by screen or file count. Split only where ownership, dependency direction and release lifecycle are independently meaningful.

## Portfolio host integration and lifecycle

- New portfolio consumers use `ProjectPortfolioReadPort`, immutable records and host-owned authenticated context.
- Prefer one `ProjectPortfolioReadContext` override; the adapter and trusted tenant/workspace/principal scope must come from the same authenticated host session.
- Use `ProjectPortfolioReadHostScope` to isolate the Riverpod container for a session. Change its opaque `sessionRevision` on every principal, tenant or workspace transition.
- Never derive trusted scope or session revision from route parameters, query strings or editable UI state.
- The revision is a lifecycle key, not an identity or authorization grant. The adapter must authorize every operation.
- Keep old provider containers and cached state out of the new authenticated subtree. Do not share provider caches across contexts.
- Retain granular provider overrides only as a compatibility bridge.
- Do not claim legacy synchronous screens are migrated until every consumer, loading/empty/error/retry state, saved view and create/edit workflow has been traced and tested.

## Validation

For each changed package inspect `pubspec.yaml`, public barrel, README, tests and all consumers. Run formatter, analyzer and package tests in the actual workspace. Report checks that could not run; never infer test success from source inspection.

- New UI consumers should use the host-injected async providers in `project/states/project_portfolio_read_providers.dart`.
- The host must override both `projectPortfolioReadPortProvider` and `projectPortfolioReadScopeProvider`; their defaults intentionally fail closed.
- Never use route/query values or editable UI state to construct trusted scope.
- Invalidate/recreate `projectPortfolioReadSessionProvider` when the authenticated tenant, workspace or principal changes, and when a fresh portfolio snapshot is required.
- Do not claim legacy synchronous screens are migrated until every consumer, loading/empty/error/retry state, saved view and create/edit workflow has been traced and tested.


## Atomic portfolio host binding

- Prefer overriding `projectPortfolioReadContextProvider` with one immutable `ProjectPortfolioReadContext` pairing the adapter and trusted scope.
- Build both values from the same authenticated host session; never derive scope from route/query/form values.
- On principal, tenant or workspace changes, replace the host ProviderScope/container or invalidate the context and all dependent portfolio providers before rendering the new context.
- The adapter must authorize each operation independently. Scope is a storage/query partition, not an authorization grant.
- Do not share provider containers or cached read sessions across authenticated contexts without full-scope cache partitioning.
- Keep the legacy granular providers only as a compatibility bridge; new host integrations should use the atomic context.
## Project snapshot migration

- Preserve all four known legacy snapshot keys in
  `ProjectLegacySnapshotKeys`; never silently rename or merge streams.
- Migrate each key independently through `ProjectSnapshotMigrator`. Keep the
  source read-only and retained; do not add automatic source deletion.
- A target conflict is not permission to overwrite. Stop and require explicit
  recovery/ownership resolution.
- Verify target read-back before reporting migration success. Coordinate
  concurrent migration workers in the host; the package helper is not a
  distributed lock or compare-and-swap implementation.
- Legacy keys are unscoped. Never copy them into a tenant/workspace/principal
  until the host proves ownership of the old local data.

## Project scoped provider composition

- Bind all four Project snapshot repositories through the single
  `projectSnapshotStorageContextProvider`; do not override individual stores
  with independently sourced tenant/workspace/principal values.
- Every host must supply the context from the authenticated session before
  mounting legacy Project providers. The provider default throws a clear
  configuration error; there is no implicit LocalDB, memory or demo fallback.
- Never restore an unscoped LocalDB fallback to preserve apparent compatibility.
  Hosts must explicitly implement a scoped adapter and separately migrate old
  data only after ownership is proven.
- Replace the Project ProviderScope/container on tenant, workspace or
  principal changes; do not reuse notifier state across identities.
- Do not run the M2.12 legacy migration until the host proves ownership of the
  old unscoped LocalDB snapshot. Provider binding does not migrate data.


## Legacy snapshot migration readiness

- Treat the M2.15 readiness audit as the current gate: no concrete legacy source backend, encryption configuration or ownership mapping has been verified.
- The standalone host's general Hive boxes are not evidence of the former Project LocalDB data location. Never guess a source backend or key configuration.
- Do not run migration during startup, plugin activation or provider construction. Require explicit host orchestration, source provenance, ownership proof, backup and operator-visible dry-run.
- Validate raw per-key snapshot schema before repository decoding; malformed snapshots must not be silently treated as empty.
- Coordinate workers with a host-level lock/conditional claim per source identity, target scope and key. The single-key package migrator is not a distributed lock or four-key coordinator.
- Preserve source data and refuse differing target overwrites. Require target read-back plus consumer decode verification before marking a key complete.
- Keep concrete legacy storage adapters in the owning host; do not reintroduce an unresolved application database dependency into Project Management.


## Typed legacy snapshot source outcomes (M2.16)

- Implement `ProjectLegacySnapshotSource` only in the host that owns the verified legacy backend.
- Return `ProjectLegacySnapshotMissing` only after a successful source check confirms the key is absent.
- Return `ProjectLegacySnapshotAvailable` only after source access, decryption, schema validation and required ownership checks succeed.
- Return `ProjectLegacySnapshotRejected` for corrupt data, unsupported schema, decryption failure, access denial, unverified ownership or unavailable source. Never map these failures to missing/empty.
- Diagnostic codes must be non-sensitive; never include raw snapshot values, exception text, passwords or key material.
- Treat historical hard-coded encryption-password defaults as compromised. Never restore or reuse them as current credentials.
- Unexpected source exceptions must stop migration before target access. Rejected source results must not read or write the target.
- Do not implement a guessed LocalDB/Hive adapter. The concrete backend and cryptographic implementation remain unverified.


## Compiled Project plugin adapter (M2.18)

- The compiled host adapter lives at `packages/alhambra_plugin_project`,
  matching the standalone app's declared package path.
- Keep it thin: it may compose the Project asynchronous portfolio read screen
  and host-provided read context, but must not duplicate Project domain logic,
  create a plugin manager/router, or expose legacy route catalogs.
- Compose through `injectedDomainPluginPacksProvider`, never the Pro plugin
  list. Hosts that do not select Project should not depend on the adapter.
- The adapter's `ProjectPortfolioReadContext` and session revision must be
  constructed from one authenticated host session. Recreate the plugin when
  principal, tenant or workspace changes.
- `ProjectStorageScope` and plugin capability metadata are not authorization.
  The injected read port must authorize every query.
- Existing PluginManager owns contribution cleanup. Do not add a second
  registry or manual cleanup path.
- M2.18 is read-only and does not activate legacy Project routes, writes,
  Finance, Gantt, Scrumboard, storage or snapshot migration.
- See `Docs/PROJECT_PLUGIN_ADAPTER_M2_18.md` for the package boundary and
  validation scope.
## Standalone host composition audit (M2.17)

- The standalone `alhambra/` application does not currently compose Project
  Management. Its Community plugin bundle has no Project plugin, and its
  bootstrap does not override `injectedDomainPluginPacksProvider`.
- Do not interpret the required Project snapshot storage provider as a
  standalone-app startup failure while Project consumers are not mounted.
  Any host that mounts those consumers must still provide the authenticated
  storage context before they are read.
- The standalone host's declared `packages/alhambra_plugin_project` path was
  absent from the audited main tree. Do not redirect it to
  `ky_project_management` without first creating and validating a thin
  compiled host adapter with the existing plugin runtime.
- Project route definitions do not prove host registration or reachability.
  Verify actual Router/view contribution registration before claiming that a
  Project route is available.
- Compose Project through the existing
  `injectedDomainPluginPacksProvider` seam, not the Pro-edition plugin list.
  Keep Project optional for hosts that do not select it.
- See `Docs/PROJECT_HOST_COMPOSITION_AUDIT_M2_17.md` for the verified source
  inventory and M2.18 acceptance gates.


## Optional Project domain-pack composition (M2.19)

- Embedding hosts may use `ProjectManagementPluginPack.create` from
  `packages/alhambra_plugin_project` to produce the compiled Project plugin
  list for `injectedDomainPluginPacksProvider`.
- Compose that list with other domain plugins in the host composition root;
  do not replace unrelated domain packs or use `injectedProPluginsProvider`.
- The factory is opt-in and does not activate Project by itself. A host that
  omits Project must not depend on the adapter package.
- Build the supplied read context and opaque session revision from the same
  authenticated session. Recreate the plugin list and authenticated
  ProviderScope/container on principal, tenant or workspace transitions.
- The factory is not a session manager and does not authorize queries. The
  injected read port remains responsible for authorization on every request.
- Do not wire the standalone Community host to a fake/demo Project backend to
  make the plugin appear enabled. Wait for a real host-owned read adapter and
  trusted session integration.
- See `Docs/PROJECT_HOST_COMPOSITION_M2_19.md`.


## Authorized Project portfolio reads (M2.20)

- Wrap host-owned `ProjectPortfolioReadPort` implementations with `AuthorizedProjectPortfolioReadPort` from `packages/alhambra_plugin_project` whenever they are exposed to the Project UI.
- Construct `ProjectPortfolioAuthorizationContext` only from the verified host principal and trusted tenant/workspace/principal scope. The principal ID must match the scope principal ID.
- Every portfolio and single-project read must pass the existing `AuthorizationService` check for `project:read` before reaching the delegate. Denials and authorization errors fail closed.
- The delegate must independently apply tenant/workspace predicates to the actual query. Authorization metadata does not filter database rows, and `ProjectPortfolioRecord` currently has no tenant/workspace identity fields.
- Configure real membership/role/policy repositories and durable audit sink according to host requirements. Never use permissive test authorizers in a production composition.
- Do not derive principals from route parameters, UI state or the `ProjectStorageScope` alone. Do not add fallback identities or demo data.
- Recreate the authorization context, plugin and authenticated ProviderScope when principal, tenant or workspace changes.
- See `Docs/PROJECT_AUTHORIZED_READ_ADAPTER_M2_20.md`.

## Tenant-safe Project read projections (M2.21)

- The portable `ProjectPortfolioRecord.tenantId` and `workspaceId` fields are nullable only for source compatibility; authorized host reads require both to be present, non-empty and equal to the bound trusted scope.
- Populate these fields from authoritative persisted row identity. Never copy request scope into returned records to make validation pass.
- The authorized adapter rejects missing, blank, cross-tenant and cross-workspace records for both portfolio and individual-project reads.
- Host query implementations must still enforce tenant/workspace predicates in the actual query and should use database row-level controls where supported. Returned-row validation is defense in depth, not a substitute for query filtering or database security.
- Legacy unscoped records may remain usable in non-authorized compatibility paths, but must not be exposed through the authorized adapter until their provenance and scope are verified.
- See `Docs/PROJECT_TENANT_SAFE_READ_CONTRACT_M2_21.md`.

 
## Project read-adapter conformance (M2.22)

- Host implementations should run `alhambra_project_test` from dev_dependencies against isolated tenant/workspace fixtures.
- Provide deterministic existing and absent project IDs. The suite intentionally probes mismatched tenant and workspace scopes; never run it against production data.
- Treat the suite as black-box contract evidence only. It cannot prove actual SQL/API tenant predicates, database row-level security, or that scope fields were honestly mapped from persisted rows.
- Keep dedicated host adapter tests for authorization-before-query ordering, denial, policy-service failures and backend query errors.
- Never add test-support packages as runtime dependencies.


## Production Project query adapter gate (M2.23)

- `CallbackProjectPortfolioReadPort` is a delegate wrapper, not a tenant-safe
  persistence adapter. It does not enforce tenant/workspace query predicates.
- `ProjectPortfolioRepository` and `demoProjectPortfolio` are demo/legacy
  fixtures. Never wire them into the authenticated compiled Project plugin.
- Do not add a Project SQLite/Sembast/Hive/remote adapter until the owning
  host's authoritative persistence model and deployment constraints are
  identified.
- Every production portfolio and single-project query must enforce trusted
  tenant/workspace predicates in the backend query before data is returned.
  Returned-row validation is defense in depth only.
- Map tenant/workspace IDs from persisted row metadata; never copy request
  scope into records to make validation pass.
- Keep authorization-before-query tests, cross-tenant/workspace backend
  integration tests, and missing/corrupt-scope rejection tests.
- When pagination is added, require deterministic ordering, bounded page
  sizes, scope/filter/order-bound opaque cursors, explicit expiry and documented
  snapshot consistency. Never accept raw SQL or arbitrary client field names.
- Clear query caches and in-flight sessions on principal, tenant or workspace
  changes. Preserve backend failures as errors, not empty portfolios.
- See `Docs/PROJECT_PRODUCTION_QUERY_READINESS_M2_23.md`; M2.24 must implement
  the adapter against a verified host backend or explicitly remain blocked.


## Project SQLite portfolio adapter (M2.24)

- `ky_project_sqlite` is an optional adapter over the existing
  `alhambra_data.Database` contract. Do not add a second database abstraction.
- The host owns database open/close, file path, encryption, backup/restore and
  database-global migration orchestration. The adapter creates only its
  namespaced Project table and indexes.
- Every read must constrain both tenant and workspace in SQL. Returned scope
  identity must come from persisted columns, not copied request values.
- Use the composite tenant/workspace/project key; never assume project IDs are
  globally unique.
- Keep this adapter optional. Remote/API hosts should implement the existing
  read port without depending on SQLite packages.
- `saveRecord` and `deleteProject` are persistence primitives, not domain
  commands or authorization. Host code must authorize writes and preserve
  validation, revision, audit and outbox behavior.
- Do not wire the demo portfolio repository into the authenticated plugin.
- No pagination, RLS, encryption, sync, migration of legacy LocalDB or device
  durability claim is implied. See
  `Docs/PROJECT_SQLITE_QUERY_ADAPTER_M2_24.md`.


## Project portfolio page reads (M2.25)

- Keep `ProjectPortfolioReadPort` stable; pagination is an optional, separately
  versioned capability, not a breaking change to the legacy full-list contract.
- Treat cursors as continuation hints, never as authorization. Authorize every
  page request and apply tenant/workspace predicates in the backend query.
- Bind cursors to scope, normalized filters, sort version, complete ordering
  key and expiry. Reject mismatches; never silently restart.
- Use bounded keyset pagination with deterministic unique ordering. Do not
  accept raw SQL, arbitrary client sort columns or unbounded page sizes.
- Base64 encoding is not cursor integrity protection. Use host-managed signing
  when tamper resistance is required; never embed secrets or records.
- Document live-dataset consistency honestly. Do not claim snapshot semantics
  without a backend snapshot/version mechanism.
- See `Docs/PROJECT_PORTFOLIO_PAGINATION_CONTRACT_M2_25.md`.
## Project schedule persistence and audit boundary

- Do not treat legacy `ky_project` task StateNotifier providers or Construction's `scheduleProvider` as durable schedule repositories; both currently mutate process-local state.
- Do not bridge those local providers into Gantt host snapshots or activity history.
- Do not overload `ProjectSnapshotStore` for schedule command execution or append-only audit events. Its current read/write JSON snapshot contract has no transactional command, revision, idempotency, append or cursor semantics.
- General Project Management and vertical-specific schedule ownership must be decided explicitly before introducing a shared task aggregate. Construction-specific schedule semantics remain owned by Construction.
- Durable activity/outbox records must be created at the authoritative schedule mutation transaction boundary, never from UI callbacks, Riverpod state changes or Gantt presentation.
- A host must provide trusted tenant/workspace/principal context, per-request authorization, revision checks, idempotency and transactional persistence before enabling Gantt schedule writes.
- See [Project schedule write-path audit M31](../../Docs/PROJECT_SCHEDULE_WRITE_PATH_AUDIT_M31.md) before adding schedule persistence or activity adapters.


## Optional Project portfolio pagination (M2.26)

- Keep the original `ProjectPortfolioReadPort` full-list methods unchanged.
  Paged reads use the separate `ProjectPortfolioPageReadPort` capability.
- Derive `ProjectPortfolioPageQuery.scope` from the same authenticated host
  context used for authorization; never accept scope from route or form input.
- Every page query must constrain tenant and workspace in SQL before applying
  `LIMIT`. Page size is bounded (1–100); search is normalized and limited to
  the Project name and summary.
- Use the fixed `projectPortfolioSortV1` ordering and keyset continuation;
  do not add offset pagination or client-controlled sort expressions.
- Supply a host-owned authenticated `ProjectPortfolioCursorCodec`. It must
  authenticate all claims; base64/JSON alone is not integrity protection.
- Validate cursor version, tenant, workspace, normalized search, sort version,
  last key and expiry on every request. Reject invalid cursors; never restart
  silently or use a cursor as an authorization grant.
- Authorize every page request independently. Clear page caches and in-flight
  work when principal, tenant or workspace changes.
- The SQLite page query uses JSON field extraction for name/summary filtering.
  Verify the selected SQLite engine supports `json_extract` on every target.
- Live keyset pagination is not a stable snapshot: concurrent inserts/deletes
  may affect later pages. Do not claim snapshot consistency without a separate
  persisted snapshot/version mechanism.
- Run pagination tests against disposable data and a test-only cursor codec;
  production hosts must supply their own cryptographically authenticated codec.
- See `Docs/PROJECT_PORTFOLIO_PAGINATION_IMPLEMENTATION_M2_26.md`.
## Generic Project Schedule ownership (M32)

- The generic Project schedule domain is reserved for a distinct optional `ky_project_schedule` capability; do not expand Project Management or Gantt into the canonical task store.
- Project Management owns portfolio, lifecycle and governance. It may consume schedule projections but does not own executable task aggregates.
- Construction owns construction-specific schedule semantics and commands. Any Gantt integration must use a host-owned adapter; never import Construction models into Gantt.
- Gantt owns visualization and user intent only. The host selects and injects a schedule adapter; generic Project Schedule and Construction are independently optional.
- Keep `ky_project_core` limited to neutral shared identifiers/references unless multiple capabilities prove a stable shared primitive is needed.
- Do not implement persistence, an outbox, or a generic task store until the M33 aggregate/consumer design and the host's actual transaction boundary are verified.
- See `Docs/PROJECT_SCHEDULE_OWNERSHIP_DECISION_M32.md`.


## Generic Project Schedule domain design (M33)

- Follow `Docs/PROJECT_SCHEDULE_DOMAIN_DESIGN_M33.md` before creating the reserved `ky_project_schedule` package.
- Keep task lifecycle status separate from Scrumboard/legacy board columns; keep time tracking outside the schedule aggregate.
- Represent dependencies as a graph of multiple edges. Never collapse the domain to Gantt's current single `dependsOn` field or write a lossy Gantt projection back as a full task.
- Use Project-calendar civil dates, integer progress basis points and opaque task/schedule revisions as defined by M33.
- Commands must be idempotent and revision-aware; trusted scope/actor/authorization remain host responsibilities.
- No database, outbox, migration or Gantt adapter is approved by M33. M34 is limited to pure-Dart domain foundations after consumer and package checks.
