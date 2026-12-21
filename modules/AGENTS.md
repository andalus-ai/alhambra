# Legacy Module Organization Rules

These instructions apply to all paths under `modules/**` and supplement the repository root `AGENTS.md`. More specific package instructions may add constraints but must not weaken these rules.

## Status and classification

The `modules/` tree is transitional and heterogeneous. A directory may be a legacy source tree, nested Dart/Flutter package, standalone legacy application, optional UI contribution, platform adapter, domain capability or vertical/product pack. Do not infer plugin readiness from its name, a `pubspec.yaml`, or a README alone.

Before work, classify the target as one of:
- **Capability:** cohesive domain or application capability that can be selected independently.
- **Presentation contribution:** screens/widgets/views that consume host-owned data and commands.
- **Adapter:** optional integration with platform, device, persistence, networking or external service.
- **Vertical/product pack:** composes capabilities for a business context; does not fork their domain ownership.
- **Legacy host/application:** app shell, route wiring, global providers or persistence composition that must stay host-owned.
- **Shared primitive:** genuinely domain-neutral UI or utility with no product policy.

Record uncertain ownership as an explicit audit question; do not silently relocate it.

## Mandatory catalog discovery and registration

Before any implementation under `modules/**`, read [the Package & Capability Catalog](../Docs/PACKAGE_CAPABILITY_CATALOG.md) and search both its package manifest inventory and this source-only module index. Identify the canonical owner and exact public contract before creating or extending code.

- Every new or existing package manifest under `modules/**` must have an exact path entry in `Docs/architecture/PACKAGE_CAPABILITY_OWNERSHIP_M2.json`.
- Every independently meaningful source-only module/family must be registered in `modules/README.md`, with classification, owner, purpose, manifest status, docs and caveats.
- Update both registries in the same PR when a package is created, removed, moved or reclassified; update the source-only index when module ownership/family structure changes.
- Never mark a package/plugin as reusable or ready based only on its folder, manifest or README. Record evidence and unknowns explicitly.
- A PR adding or changing a module/package must include a **Catalog and reuse** section describing searched entries, canonical owners, reused APIs, registration changes and any justified new ownership.

## Reuse-first implementation policy

Before adding, extracting, renaming or replacing any capability, search the
entire repository for an existing implementation and read its nearest
`AGENTS.md`, README, public barrel, package manifest, tests and consumers.
Do not start by creating a new package, model, service, controller, widget,
provider, route, persistence table or plugin contract.

For every proposed feature, record a reuse decision before implementation:

1. **Existing owner:** identify the canonical module/package and exact public
   API, model, service, widget, adapter or plugin contract to reuse.
2. **Composition:** explain how the target module consumes it through its
   public API or a narrow host-injected port. Do not import another module's
   private `src/` files or persistence entities.
3. **Gap:** state the concrete missing behavior that cannot be met by
   configuration, composition, extension points or a compatibility adapter.
4. **New ownership:** create a new implementation only when no suitable owner
   exists or a documented domain boundary proves that ownership is distinct.
5. **Lifecycle:** define versioning, migration, compatibility, tests and
   deprecation/removal evidence for any replaced implementation.

Reuse is not permission to create cyclic dependencies or couple unrelated
products. Keep one canonical owner and integrate through stable contracts,
host adapters, events or read models. Prefer capability composition over
copy/paste, forked models, duplicate business rules or a new "common" package
that merely relocates duplication.

When functionality already exists in another module, extend that owner or
add an adapter/contribution there rather than cloning it. If ownership is
unclear, stop and record the ambiguity as an audit item; do not guess.

Every implementation PR must include a concise **Reuse and ownership** section
listing existing modules inspected, canonical owners reused, integration
contracts, and any intentionally new capability with its justification.

## Product composition

Alhambra must support products that select only the capabilities they need, including Commerce-only, POS-only, Project-only and Project + Finance. Therefore:
- Optional capabilities must not become mandatory dependencies of neutral foundations or unrelated product profiles.
- POS composes shared Product/Catalog/Cart/Checkout/Order/Payment/Inventory capabilities; it must not become a second owner of those domains.
- Vertical packs such as F&B, Farmer or Distribution compose reusable capabilities and host adapters.
- Home/Admin/Workspace are reusable shells. Dashboard and other feature screens are optional contributions.
- A host may consume a capability's ports without using its default UI.
- Device integrations are optional adapters; provide a no-hardware or unsupported state where appropriate.

## Plugin boundary

- Reuse Alhambra's existing `AlhambraPlugin`, `PluginMetadata`, `PluginContext`, `PluginPackageManifest` and contribution registrars.
- Plugin implementations are trusted compiled Dart code selected by the host. Do not imply downloaded code execution or sandbox isolation.
- Keep plugin contracts independent of the transitional `alhambra/` application, global Riverpod providers, GoRouter configuration, app service locators and persistence entities.
- Inject narrow read/command ports and immutable DTOs. The host owns concrete services, trusted identity/tenant scope, authorization, routing, persistence and deployment composition.
- Capability declarations, navigation visibility and client-side role flags are not authorization.
- Activation must clean up partial registrations on failure; deactivation must release plugin-owned resources idempotently.

## Consolidation safety

- Search all import/export/part references, route names/deep links, provider registrations, generated code, persisted keys/JSON fields and tests before moving or deleting files.
- Distinguish identical blob content from semantic duplication. Placeholder files, status artifacts, generated metadata and compatibility aliases must not be merged into domain models.
- Do not create a package for every screen or folder. Split only when ownership, dependency direction, independent adoption or release lifecycle warrants it.
- Prefer additive migrations and compatibility exports/adapters. Document the deprecation window and the evidence required for removal.
- Keep package manifests explicit: supported Dart/Flutter range, version, publication policy, dependencies, assets, platform support and tests.
- Keep dependency graphs acyclic. Use a host adapter for cross-capability integration instead of mutual package dependencies.

## Validation

For each changed package:
1. Inspect its `pubspec.yaml`, public barrel, README, local AGENTS instructions, tests and consumers.
2. Run formatter, analyzer and tests in its actual workspace.
3. Test plugin metadata, activation, partial-failure cleanup, duplicate activation and owner-scoped deactivation when it is a plugin.
4. Test host composition without the legacy app/global provider registration.
5. Check route/deep-link, serialization and import compatibility when migrating legacy code.

Report exact commands and outcomes. If a check cannot run because the repository checkout/workspace or SDK is unavailable, say so; never infer success.


## Federated module localization

- Each module owns its static ARB catalogs, generated localization API, message descriptions, placeholder contracts and per-locale coverage.
- Reuse the optional `packages/alhambra_localization` contracts for locale identity and shared formatting; do not create another locale parser or flat-map translation engine.
- A module's standalone host composes its own delegate. A different product host includes that delegate only when it composes the module.
- Use generated context-scoped localization accessors in new UI. Existing maps/providers may remain only as compatibility facades while their consumers are migrated; do not add new legacy call sites.
- Keep locale persistence and supported-locale policy at the application host boundary. Module UI contributions should accept host-composed locale context rather than introduce global locale singletons.
- Keep domain models, service errors and provider contracts locale-neutral. Localize stable codes/structured values at presentation boundaries.
- Run `flutter gen-l10n` from the owning package after ARB changes and validate catalog key parity, placeholders, delegate coverage and fallback behavior.


## Layout collaboration event continuity (M42)

- Reuse `LayoutCollaborationEventCursor` in `alhambra_layout_collaboration`; do not create a second cursor/deduplication service in editor or host packages.
- The host owns authoritative per-document sequence assignment, snapshot/checkpoint consistency, buffering, replay and persistence. Advance only on the exact next sequence.
- The cursor's bounded duplicate window is an optimization only. Older-than-window events require authoritative reconciliation; durable idempotency remains host-owned.
- A gap, stale event or uninitialized cursor requires authoritative reconciliation; never infer ordering from timestamps or local counters and never silently apply changes across revision gaps.
- Keep notifications as invalidation hints, not document patches. Test duplicates, gaps, stale/out-of-order events, invalid checkpoints and monotonic checkpoint behavior.


## Layout collaboration session cursor integration (M43)

- Reuse the M42 `LayoutCollaborationEventCursor` inside `LayoutCollaborationSession`; do not create another event-ordering or deduplication mechanism.
- In sequence mode, require host-assigned per-document event sequences and an authoritative checkpoint paired with the snapshot. Buffer events during connect/reconnect and drain only after checkpoint establishment.
- Emit only contiguous events. Missing sequence, gap, stale/conflicting event or uninitialized cursor must stop event delivery and transition to `reconnectRequired`.
- Sequence-mode reconnect requires a fresh authoritative snapshot checkpoint. The host owns replay/snapshot recovery and stale-revision conflict resolution; do not silently merge or apply notifications as patches.
- Preserve legacy unsequenced transports only as invalidation-only compatibility mode; never claim continuity guarantees for them.
- Keep notifications as invalidation hints, not document patches. Test duplicates within and outside the retained window, gaps, conflicting sequence identities, invalid checkpoints and monotonic checkpoint behavior.


## Sequenced collaboration gateway (M43)

- Keep the existing `LayoutCollaborationGateway` contract source compatible.
  Ordered event delivery is an opt-in `LayoutSequencedCollaborationGateway`
  capability, not a replacement required of every host.
- A sequenced snapshot must pair presence with the exact host event checkpoint
  from one consistent read boundary. Never sample these independently.
- Event sequence numbers are host-assigned, per-document, stable across retry,
  and strictly positive. The client cursor never allocates sequence values.
- Do not claim session-level gap safety until buffering, checkpoint install and
  contiguous event processing are integrated and tested in the session runtime.
- Hosts retain ownership of sequence allocation, authorization, replay,
  transactional consistency and durable idempotency.
## Layout collaboration runtime (M41)

- Keep `alhambra_layout_collaboration` pure Dart and transport-neutral. Do not add WebSocket/Firebase/Supabase clients, timers, local clocks, auth providers or persistence to the package.
- Treat connect/reconnect/close as lifecycle epochs. Async gateway responses and stream callbacks from a superseded epoch must never restore connected state, install a lease or emit stale changes.
- Close must reject new work synchronously, drain in-flight gateway operations, release the final tracked leases and close streams idempotently.
- Serialize lease operations per exact asset-version key. Reject overlapping acquire/renew/release instead of allowing stale completions to overwrite newer local state.
- Best-effort cleanup of a late acquire/renew result is not authorization. Hosts must enforce tenant scope and the current fencing token atomically during publication; failed release is bounded by authoritative server expiry.
- Keep caller-owned renewal/reconnect scheduling and server-authoritative UTC inputs. Do not introduce hidden timers or DateTime.now().
- Add deterministic completer-driven tests for late gateway responses, overlapping operations, reconnect supersession and repeated close. Report format/analyzer/test execution separately from authored tests.


## Session sequenced event continuity (M44)

- Preserve M41 lifecycle epochs, operation draining and close semantics when integrating the M42 cursor and M43 sequenced gateway.
- Subscribe before loading the host's atomic snapshot/checkpoint pair; buffer events until the checkpoint is installed.
- Discard buffered events represented by the checkpoint, then accept only contiguous host sequences. Ignore exact duplicates; gaps, stale events and uninitialized cursors require reconnect/reconciliation.
- On continuity failure, invalidate the current lifecycle epoch and stop emitting notifications. Never silently apply across a gap.
- Keep legacy gateways source compatible as invalidation-only streams. A host's implementation of the sequenced interface is a promise of stable sequence identity, consistent snapshot/checkpoint reads and replay semantics.


## Bounded collaboration replay (M45)

- Add replay only as an optional extension of the existing sequenced gateway; preserve legacy and M44 implementations unchanged.
- A replay response is either the complete contiguous exclusive range after the requested cursor through one atomically sampled high-watermark, or explicitly unavailable with no partial events.
- Validate sequence continuity and nonblank stable change IDs at the contract boundary. Never infer completeness from event count, timestamps or a live-stream callback.
- Hosts own replay retention, authorization and race-free replay/live handoff. On unavailable history, consumers must load a new atomic snapshot/checkpoint pair.
- Keep replay events as invalidation hints. Do not apply them as document patches or introduce a client-side durable event store, transport, timers or hidden retries.


## Replay-assisted collaboration reconnect (M46)

- Keep replay integration inside the existing collaboration session and optional `LayoutReplayableCollaborationGateway`; do not introduce a second event pipeline or client-side event store.
- Subscribe to live sequenced events before requesting replay. Buffer live events until the replay high-watermark is installed.
- Start replay from the cursor's last accepted sequence. Apply replay events through the same cursor used for live events.
- Discard buffered events covered by the complete replay high-watermark; require buffered events above it to remain contiguous. Never infer completeness from arrival order or timestamps.
- On unavailable replay, use a fresh atomic snapshot/checkpoint. Never consume partial replay or reset a cursor backwards.
- Preserve legacy gateways and sequenced gateways without replay through snapshot/invalidation fallback.
- Keep replay notifications as invalidation hints, not document patches. Hosts own replay/live atomicity, retention, authorization and durable idempotency.
- Preserve lifecycle epochs, in-flight operation draining, lease fencing and idempotent close. Reconnect must invalidate old callbacks before subscribing to a replacement stream.
- Test replay overlap, buffered live handoff, retention expiry fallback, cursor mismatch and reconnect/close races. Report SDK/toolchain execution separately from authored tests.


## Layout collaboration replay/live race conformance (M48)

- Carry the reusable host fixture suite forward; do not create a second replay
  contract or another event cursor.
- In adapter tests, establish a real live-subscription readiness barrier before
  racing replay with concurrent production commits. Do not use arbitrary
  delays as evidence that a network subscription is active.
- Flush or await delivery of all committed live notifications before asserting
  the union of replay and live sequences. The union must cover every committed
  sequence after the initial checkpoint; overlap is allowed only when the
  sequence retains the same stable change ID.
- Exercise the race against the actual host transport and persistence adapter.
  A fake in-memory gateway can test the client algorithm but cannot establish
  database transaction isolation or broker handoff guarantees.
- Add separate concurrent transaction tests proving snapshot/checkpoint and
  replay/high-watermark consistency under writes, plus tenant/workspace/
  document authorization and durable idempotency tests.
- Keep the production collaboration package transport-neutral. Test barriers
  belong only in host adapter fixtures, not in production gateway interfaces.


## Layout collaboration host lease fencing conformance (M49)

- Reuse the existing `LayoutCollaborationGateway` lease contract and
  `LayoutEditLease.fencingToken`; do not add a second lease manager or token
  allocator in the editor package.
- Host adapter tests should reuse
  `test/support/layout_collaboration_lease_conformance.dart` and coordinate
  concurrent acquire operations at the real persistence boundary.
- Exactly one competing acquisition may become the active owner. Fencing
  tokens must increase after ownership is released or expires.
- A delayed release or renewal carrying an old fencing token must never mutate
  a successor lease. Repeated release of the same lease is idempotent.
- Enforce the current owner and fencing token atomically at the content-write
  boundary; successful lease acquisition alone is not authorization to publish.
- Test tenant/workspace/document isolation, transaction rollback, durability
  and concurrent writes against each actual host storage adapter. The
  transport-neutral conformance suite is behavioral coverage, not proof of
  database isolation or durable enforcement.
- Keep authoritative time and deterministic race barriers in host test
  fixtures. Do not add clocks, timers, persistence or test hooks to production
  collaboration interfaces.


## Layout collaboration atomic publication fencing (M50)

- Reuse `LayoutEditLease.fencingToken` and the optional
  `LayoutFencedPublicationGateway`; do not add a second lease or revision
  authority in editor packages.
- A host publication transaction must atomically authorize tenant/document
  scope, verify the current lease owner and fencing token, compare expected
  immutable asset version and host revision, enforce the complete idempotency
  command identity, commit the new immutable version, and append the sequenced
  event/outbox record.
- Never perform a lease check and durable write as separate operations.
  Stale fencing tokens must fail closed even if the lease holder's process
  resumes after expiry.
- Authenticate and authorize tenant/document scope before idempotency lookup;
  an exact retry then returns the original result even if the lease has since
  expired or the asset revision has advanced. Bind the key to the complete
  normalized command (actor, document, expected revision/version, target
  version, source revision, changed-part set and content digest). Any command
  mismatch for a reused key is an idempotency conflict with no mutation.
- For a new command, enforce current lease/fencing and expected revision in the
  same transaction as immutable publication and outbox append. A revision
  conflict returns current authoritative state.
- Run the fenced-publication conformance suite against each real storage
  adapter and test transaction rollback, concurrent competing publications,
  tenant/document isolation, durable retry behavior and outbox atomicity.
  The neutral package contracts do not prove these database guarantees.
- Keep concrete persistence, identity, authorization and transaction
  composition in host adapters. Do not add a database dependency to
  `alhambra_layout_collaboration`.


## Layout collaboration complete idempotency identity (M51)

- Treat an idempotency key as the identity of the complete normalized
  publication command, not merely the content digest.
- After authenticating and authorizing tenant/document scope, compare actor,
  document, expected asset/version and revision, target immutable version,
  source revision, changed-part set and content digest before lease/revision
  checks for a previously recorded key.
- Reusing a key with any changed command field must return
  `idempotencyKeyConflict` and must not mutate the asset, host revision or
  sequenced event/outbox.
- Reuse
  `test/support/layout_collaboration_fenced_publication_conformance.dart`
  and exercise actor, expected-revision, source-revision and changed-part
  mismatches against the production adapter transaction. Do not use client
  mocks as evidence of durable idempotency.
- Preserve exact-retry behavior after lease expiry or later revision changes;
  the original committed result is returned only after authorization succeeds.


## Layout collaboration host persistence selection (M52)

- Keep `alhambra_layout_collaboration` transport-neutral and persistence-free.
- Before implementing a host adapter, read
  `modules/digit/docs/LAYOUT_COLLABORATION_HOST_PERSISTENCE_BOUNDARY_M52.md`
  and identify the actual layout-owning host, its consumers, trusted tenant
  identity, asset repository, transaction engine, migration path and outbox.
- Do not treat `InMemoryDatabase`, `DefaultResourceTransactionManager`,
  `LayoutAssetLibrarySnapshot` or POS outbox storage as a durable
  collaboration adapter. Their current contracts do not establish the
  required multi-record atomicity and isolation.
- Reuse existing host-owned database, asset, authorization and outbox
  capabilities where their real transaction semantics satisfy the contract.
  Do not add a parallel persistence abstraction or couple the neutral package
  to a concrete database/broker.
- Bind M48/M49/M50/M51 conformance suites to the real adapter and add
  rollback, multi-connection concurrency, restart/retry, tenant isolation,
  replay consistency and outbox crash-recovery tests.
- If the host or storage owner is ambiguous, stop at an explicit audit
  decision; do not invent a host or claim durable fencing.


## Layout collaboration product composition (M54)

- Alhambra products are tailored by selecting and composing capabilities. The retired standalone Kaysir app is historical; do not revive it as a universal host or target new adapters to it.
- Treat `modules/finance/` and other vertical/family folders as organizational capability families, not application runtimes or automatically installable plugins.
- Keep Restaurant spatial semantics in `modules/fnb/ky_restaurant`; keep generic document/editor/collaboration contracts in Digit; keep concrete persistence and transport in explicitly selected adapters or product services.
- The product composition root constructs trusted adapters and injects them through typed ports. Reuse the existing Alhambra plugin API/runtime for genuine plugin contributions; do not add a second plugin manager or force every capability to be a plugin.
- Select local-only, hosted multi-user or hybrid persistence semantics explicitly. SQLite/local storage is not a multi-user authoritative collaboration service by default.
- Inject authenticated principal and trusted tenant/workspace scope from the product identity boundary. Never trust tenant/actor claims from document payloads, and re-authorize reads, replay, lease operations and publication.
- Do not create a universal ApplicationHost, generic adapter package without a consumer, or production persistence implementation before a real product profile and authoritative store are selected.
- See `modules/digit/docs/LAYOUT_COLLABORATION_PRODUCT_COMPOSITION_M54.md` for the composition map and adapter acceptance gate.

## Atomic and composite UI component architecture

- Every UI component must be classified as **atomic**, **composite** or **domain/page composition** before implementation.
- **Atomic components** express one reusable visual/interaction primitive (for example, a status mark, field, icon-label pair or action control). They receive typed presentation values and caller-owned callbacks; they do not own business policy, persistence, authorization or cross-screen workflow state.
- **Composite components** assemble atomics and neutral layout primitives into a recognizable task/domain pattern (for example, a payment-method tile, invoice summary row or report-status group). They may understand domain read models for presentation, but must not duplicate domain rules or become a second owner of state transitions.
- **Domain/page compositions** arrange composites into workflows and responsive screens. Keep these in the capability's optional UI/presentation package or host, not in a neutral shared primitive package.
- Promote a component to `packages/alhambra_ui` only when its semantics are genuinely domain-neutral and multiple independent capabilities need the same behavior. Similar appearance alone is not sufficient.
- Do not create one package per widget or move domain-specific composites into the shared design system.
- Keep dependency direction one-way: domain/core → no UI dependencies; optional UI → domain/core public contracts; host → selected core, UI and adapters. Never let core import Flutter, Riverpod, routing, localization, provider SDKs or a presentation package.
- Core owns values, invariants, policies, lifecycle and ports. UI owns rendering, accessibility semantics and interaction affordances. Application/host owns state orchestration, authorization, routing, localization, responsive page composition and concrete adapter injection.
- UI emits intents through callbacks; it does not execute payment, posting, approval, authorization or persistence itself.
- Test atomic components independently and composites for composition, semantics, responsive constraints, localization inputs and caller-owned actions. Keep business-policy tests in core/application packages.

