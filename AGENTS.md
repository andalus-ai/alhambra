# Agent and Contributor Instructions

These instructions apply to the entire Alhambra repository. More specific AGENTS.md
files may refine them but must not weaken the architecture and security rules here.

## Project identity

Alhambra is a neutral, reusable Flutter UI and extension foundation. It owns
presentation primitives, design tokens, responsive layouts, generic host
composition contracts, plugin APIs/runtime, and optional infrastructure adapters.
It is not the agent runtime or a product-specific application.

Ownership:
- Alhambra: reusable UI, extension contracts, plugin lifecycle and presentation infrastructure.
- Andalus: agent runtime, orchestration, execution, policy and backend capabilities.
- Wayang: low-code/workflow authoring semantics and product-specific studio/console composition.
- Cifr UI: coding-agent workspace, editor, diff, terminal, chat and coding-specific flows.

Dependency direction is from product applications into Alhambra. Alhambra MUST NOT
import, name, or infer behavior from downstream products. Do not add product-specific
routes, screens, domain aggregates, services, or default plugin bundles to neutral packages.

## Repository map

| Path | Responsibility |
|---|---|
| packages/alhambra_core | UI-independent primitives and neutral types |
| packages/alhambra_profile | Framework-independent deployment profile contracts and preflight validation |
| packages/alhambra_ui | Design system, widgets, responsive layouts and shells |
| packages/alhambra_plugin_api | Stable plugin and extension contracts |
| packages/alhambra_plugin_runtime | Registration, lifecycle, composition and recovery |
| packages/alhambra_plugin_host | Optional application-host lifecycle composition and resource disposal |
| packages/alhambra_sdk | Extension-author API |
| packages/alhambra_identity | Optional identity integration |
| packages/alhambra_workspace | Optional generic workspace services |
| packages/alhambra_services | Optional application services |
| packages/alhambra_data* | Optional persistence adapters |
| packages/alhambra_network* | Optional networking adapters |
| packages/alhambra_numou | Optional Numou Platform REST client adapter; pure Dart and host-composed |
| packages/alhambra_intelligence | Optional intelligence integrations |
| alhambra/ | Transitional standalone host, not the public package boundary |
| Docs/ | Architecture, contracts, operations and migration guidance |

Before editing, inspect the target package's pubspec.yaml, README, public exports,
neighboring implementation and tests. Do not assume a directory name proves current status.

## Neutral foundation, shared infrastructure and capability ownership

Alhambra is a neutral application framework foundation. It is not a Commerce,
ERP, Finance, F&B or Supply Chain framework. Apply the detailed classification
and migration gates in
[Neutral Foundation and Capability Boundaries M1](Docs/architecture/NEUTRAL_FOUNDATION_AND_CAPABILITY_BOUNDARIES_M1.md).

Use these ownership levels consistently:

- **Neutral foundation:** minimal framework primitives and extension contracts;
  no business-domain vocabulary, aggregates or workflows.
- **Shared infrastructure:** optional, domain-neutral technical contracts and
  adapters reusable across unrelated capabilities (for example persistence,
  networking, localization, device and observability infrastructure).
- **Domain capability:** independently selectable business functionality.
  It owns its domain rules and use-cases, with optional adapters and UI
  contributions. Commerce/POS and Supply Chain/Inventory are capabilities,
  not foundation packages.
- **Product/application:** deployable composition that selects capabilities,
  profiles, integrations and product-specific workflows. The host is the
  composition root.

Additional rules:

- A domain is the owner of business meaning and invariants; a capability is an
  independently selectable unit that may span domain, application,
  infrastructure-adapter and presentation packages.
- Keep optional infrastructure optional. Do not make every application depend
  on identity, workspace, storage, networking, localization, intelligence or
  device integrations by default.
- Keep business aggregates and policies in their canonical capability owner.
  Reuse them through public contracts/read models; do not duplicate them in
  POS, F&B, Project or product packs.
- `alhambra_commerce_pos_*` packages belong to the Commerce/POS capability.
  The POS bootstrap is POS-specific composition, not a generic framework
  bootstrap.
- `alhambra_supply_chain_inventory_*` packages belong to the
  Supply Chain/Inventory capability. Inventory can be composed by Commerce,
  F&B, warehouse and other products without making those products dependencies
  of Inventory.
- `modules/*` is a heterogeneous legacy area, not a single domain or package
  layer. Classify each module by owner and role before changing it.
- Keep existing paths stable until manifests, imports, exports, generated
  sources, routes, providers, persisted formats and consumers are audited.
  Do not perform broad directory moves or delete duplicate-looking code based
  only on names or hashes.
- Product packs compose capabilities; they must not become canonical owners of
  shared domain models. Cross-capability collaboration uses explicit contracts,
  events or host-owned adapters, not cyclic peer dependencies.
- A bootstrap configures a named application composition. It must not contain
  canonical business rules or silently register unrelated capabilities.

## Architecture rules

### Dependency inversion and optionality
- Keep alhambra_core small and independent of Flutter where practical.
- Keep alhambra_profile pure Dart and policy-only: hosts inject configuration and effective capability identifiers; profiles do not read environment state, own secrets, grant authorization, or replace plugin lifecycle.
- Keep alhambra_ui presentation-only. It MUST NOT require identity, workspace
  persistence, search, networking, analytics, AI, or a service locator merely to render.
- Put contracts at neutral boundaries and concrete adapters in optional packages
  or the owning application.
- Avoid foundational dependencies when an injected interface, DTO or callback suffices.
- Keep package dependencies acyclic.
- Keep `alhambra_numou` optional and transport-reusing: compose `alhambra_network` and `alhambra_identity`, do not add a second HTTP stack or identity model, and add capability-specific adapters only against verified Numou REST contracts.
- Numou auth adapters must delegate OAuth/OIDC flows to injected provider ports, keep tokens in platform secure storage, and never infer tenant membership or authorization from client state.
- The host supplies authenticated request context. Never treat caller-supplied tenant, actor, organization or workspace IDs as identity, membership or authorization; Numou remains authoritative for every access decision.

### Domain policy and application adapters
- Keep domain packages independent of product-app frameworks, transport clients,
  persistence engines and service utilities. Express cross-boundary behavior as
  narrow contracts or policies owned by the domain.
- Implement transport-specific error classification, localization and safe
  user-facing copy in the application/adapter layer; inject the policy at the
  composition boundary.
- Default domain error handling must fail closed and must never expose raw
  exception text, credentials, request payloads or infrastructure diagnostics.
- Preserve existing persisted error fields during policy extraction; test both
  newly recorded failures and decoding of previously persisted snapshots.
- Do not move state/codec code into a reusable package until golden fixtures
  cover the current serialized schema and recovery semantics.
- Keep persisted-format fixtures and compatibility tests with the owning host
  until the extracted package can run them without importing host frameworks;
  retain a host integration test for legacy import paths and storage composition.
- When extracting state/codec contracts, keep one canonical golden fixture in
  the pure-Dart package, have host compatibility tests consume that fixture, and
  retain forwarding exports until downstream import migration is verified.

### Host composition
- The deployable application is the composition root. Optional host lifecycle composition may delegate to runtime coordinators, but must not duplicate plugin lifecycle semantics.
- Register only compiled plugin/layout contributions the host intends to ship.
- Keep product plugin bundles out of generic Alhambra loaders.
- Persisted navigation preferences are host-owned convenience state only: partition them by trusted workspace scope, exclude query/private payloads, and revalidate restored destinations against the live plugin registry. Never let a URL or preference establish workspace membership or authorization.
- Host navigation preference adapters must define write ordering and failure behavior. Controllers must discard stale asynchronous restores after a newer selection or trusted scope transition; process-local serialization is not cross-process durability. Host lifecycle wiring must restore only after the live plugin registry and trusted scope are ready, persist on selection and app lifecycle transitions, and report storage errors without treating preferences as authorization.
- Version persisted navigation values explicitly. Migrations must preserve unknown future formats, reject query/private payloads, and keep concrete storage dependencies in the host. Wrapper/codec tests do not prove a backend survives restart or is atomic. Reuse `alhambra_data` KeyValueStore and existing adapters such as `alhambra_data_prefs`; do not add another key/value persistence abstraction or make plugin API/runtime/UI depend on a storage provider.
- Validate storage adapters on each claimed platform. Dart VM mocks and browser unit tests do not prove native disk durability, browser refresh recovery, or cross-process atomicity; require real device/browser lifecycle tests before making those guarantees. Keep the plugin-host starter's platform support claims separate from the adapter's platform support.
- Keep RouterDelegate, RouteInformationParser, browser-history policy and route-to-runtime resolution in the application host. `alhambra_ui` must not depend on Flutter Router policy or plugin runtime. Restore routes read-only; render unknown/deactivated destinations as unavailable rather than dispatching actions or silently selecting an unrelated feature.
- Runtime plugin registration selects compiled implementations; it is NOT a mechanism
  for downloading and executing arbitrary Dart code.
- Keep compiled plugin activation independent from filesystem discovery. Public startup/discovery metadata should not require `dart:io`; isolate filesystem scanning behind conditional platform adapters. A no-filesystem platform must receive explicit trusted compiled manifests and must not imply it can enumerate host plugin directories.
- Layout capabilities express compatibility, not authorization, licensing or security.
- Preserve explicit user choices while compatible; use deterministic fallback behavior.

### Optional hardware integrations
- Device integrations are optional host/device adapters, never mandatory dependencies of neutral foundations or non-POS product profiles.
- Keep vendor SDKs, transport, discovery, pairing, platform permissions and credential storage outside generic UI/plugin contracts.
- Cash drawer operations require trusted host authorization validated by the adapter and an auditable operation; UI flags and caller-supplied strings are not authorization.
- Scanner adapters expose explicit lifecycle and resource release; printer adapters use host-issued idempotency keys.
- Do not consolidate identical legacy files until relative imports, owning domains, routes, providers, generated code, persisted settings and consumers are traced.

### Public API stability
- Treat exports, constructors, enum values, serialized fields, callbacks and lifecycle
  semantics as public API.
- Prefer additive, source-compatible changes. Document migration for breaking changes.
- Keep transport DTOs, persistence entities and product domain aggregates out of shared UI APIs.
- Do not silently change defaults, ordering, retry behavior or failure semantics.

## Identity and authorization safety

- Authorization MUST deny by default. Missing tenant context, membership/role repositories, membership, role, permission, or required audit persistence MUST NOT become an allow.
- A client-supplied principal type or organization scope is not proof of identity or authority. Hosts establish principals and scopes from trusted authentication and resource ownership data.
- SystemPrincipal is a public in-process marker, not an unforgeable credential. Construct it only inside trusted host infrastructure and grant only narrow explicit permissions.
- Capability declarations and UI visibility are not authorization. Every privileged action is checked by the owning backend.
- In-memory identity repositories are test/reference adapters, not production persistence.
- A synchronous audit callback is not durable audit. Use an awaitable audit sink and require it for operations whose policy mandates persisted audit.

## Plugin lifecycle, capability and recovery safety

Plugin code may perform side effects. Changes in this area require explicit failure analysis.

- Validate plugin IDs, capability IDs, versions, dependencies and lifecycle preconditions.
- Capability negotiation is not authorization. A declaration is not a permission grant.
- Do not invoke plugin code during discovery, negotiation, planning or read-only reconciliation.
- Recovery planning MUST be read-only. Recovery execution requires an explicit host decision.
- Never automatically retry an ambiguous side effect merely because a checkpoint or journal
  says starting, stopping, pending or failed. Inspect authoritative runtime and external state.
- Use stable operation and idempotency identifiers. A new attempt needs a new operation identity
  and fresh approval where applicable.
- In-memory stores are test/reference implementations only. Do not claim crash durability,
  cross-process safety or exactly-once effects unless the concrete adapter guarantees them.
- Durable stores must document atomicity, uniqueness, concurrency, ordering, retention and recovery.
- Outbox delivery is at-least-once unless a stronger end-to-end protocol is proven. Consumers
  deduplicate using stable event IDs.
- Fence leased worker acknowledgements with unique lease tokens and reject stale tokens.
- Never persist credentials, tokens, arbitrary plugin payloads, raw exception messages or secrets
  in checkpoints, journals, audit events or diagnostics. Use sanitized summaries and stable codes.

### Plugin navigation compatibility
- Route aliases are explicit host-owned compatibility configuration, never plugin-controlled metadata or URL input.
- Keep aliases exact, context-scoped, bounded and one-step; reject duplicate sources and never chain aliases.
- After any route migration, revalidate the canonical destination against the live contribution owner and trusted active context/workspace. An alias is not authorization or proof of plugin ownership.
- Preserve the unavailable/not-found state for unresolved routes; do not silently redirect to an unrelated destination.

## Documentation ownership

- Keep the root `README.md` as a concise repository entry point. Do not append capability-specific implementation details, milestone reports, API specifications or operational runbooks there.
- Use `Docs/README.md` as the short documentation navigation page and `Docs/capabilities/README.md` as the capability-oriented map.
- Keep module inventory and links in `modules/README.md`; keep current ownership, adoption and usage guidance beside the owning module/package in its `README.md`.
- Put durable capability contracts under `Docs/capabilities/<capability>/`, cross-cutting architecture under `Docs/architecture/`, operations/SDK/release guidance under `Docs/operations/`, and historical migration evidence under `Docs/migrations/<capability>/`.
- Existing `Docs/*.md` milestone records are not to be bulk-moved. Migrate incrementally, update inbound relative links in the same change, and preserve compatibility links when old paths may be referenced externally.
- Do not duplicate a contract across root README, module README, package README and architecture documents. Keep concise summaries with links to one canonical detailed source.
- A module README should state maturity, ownership/non-ownership, public entry point, required/optional dependencies, host composition, validation and links to detailed docs.
- Update both the capability index and local module/package documentation when adding a durable capability contract.

## Modular product composition and legacy modules

Alhambra is a foundation for many independently composed products. A product host may select Commerce only, POS only, Project only, Project + Finance, or another explicit capability set. Never assume one universal product bundle.

- Treat `modules/**` as a heterogeneous legacy area: a folder may be a source-only feature, nested Dart package, standalone legacy app, vertical/product pack, UI contribution, or platform adapter. A `pubspec.yaml` alone does not make it an Alhambra plugin.
- Read `modules/AGENTS.md` and the nearest package-specific guidance before editing a module.
- Prefer existing `alhambra_plugin_api`, `alhambra_plugin_runtime`, `alhambra_plugin_host` and `alhambra_sdk` contracts. Do not introduce a parallel module manager, manifest schema, lifecycle coordinator or contribution registry.
- Keep capability packages independently selectable. Product/vertical packs compose capabilities; they must not fork canonical domain models or make unrelated capabilities mandatory.
- Keep POS as a terminal composition over shared Product/Catalog/Cart/Checkout/Order/Payment/Inventory contracts. Keep Dashboard optional within Home/Admin/Workspace shells.
- Put device/platform integrations in optional adapter packages. A capability must remain usable without optional hardware where practical.
- Before consolidation, compare exact content and semantic behavior separately; trace imports, exports, routes/deep links, provider registrations, serialization, persisted keys and downstream consumers. Identical files named `status` or generated metadata are not evidence of a shared domain concept.
- Never bulk-move or delete legacy files based only on directory names, matching filenames or identical hashes. Preserve compatibility facades and document a deprecation window when consumers exist.
- For each module migration, record owner, public API, required/optional capabilities, host ports, package dependencies, plugin readiness, tests, migration risks and retirement criteria.
- Product composition and plugin visibility are not authorization. Hosts/backends establish trusted tenant/principal scope and authorize privileged operations.

## Package architecture scanner

- The package boundary checker must identify actual top-level Dart import/export directives, not directive-looking text in comments or string literals.
- Dart block comments may nest; lexer changes must consume the full outer comment and keep nested-comment regression fixtures.
- Keep regression fixtures for block comments, line comments, escaped/triple-quoted strings and conditional import/export URIs when changing its lexer.
- Do not silence package-boundary failures with blanket dependency additions or by excluding legacy package trees without an explicit, reviewed ownership/readiness policy.

## Source dependency graph audits

- For module consolidation work, run `python3 scripts/architecture/source_dependency_graph.py` and retain JSON/Markdown output when a review artifact is needed.
- Treat the scanner as a lexical inventory only. Manually verify conditional imports, generated sources, dynamic route/provider registration, serialization, persisted keys and downstream consumers.
- Scanner output and exact-content hashes never authorize source deletion or establish semantic equivalence.
- Run its unit tests with `python3 -m unittest discover -s scripts/architecture -p 'test_*.py'`; report actual results and environment limitations.

## Dart and Flutter conventions

- Follow dart format and the package's lint configuration.
- Prefer sound null safety, immutable value objects, final fields and explicit interfaces.
- Use descriptive names and small methods with clear side-effect boundaries.
- Keep widget build methods declarative; put orchestration and persistence in controllers/services.
- Inject clocks, ID factories, stores, publishers and external services for deterministic tests.
- Avoid global mutable state, hidden service locators and speculative abstractions.
- Keep comments focused on invariants, safety constraints and non-obvious decisions.

## Testing requirements

Tests verify behavior and contracts, not merely implementation details.

- UI: rendering, constraints, accessibility labels, empty/loading/error states and callbacks.
- Layouts: required/preferred capabilities, deterministic ranking and no-compatible-layout behavior.
- Plugin loading: independent failures, rollback, structured reporting and no product registration.
- Lifecycle: success, failure, partial side effects, compensation, checkpoint write failure and stale requests.
- Negotiation: version compatibility, required/optional requirements and deterministic provider selection.
- Persistence: duplicate IDs, revision conflicts, stale writes and concurrent workers.
- Outbox: atomic completion/enqueue, duplicate events, lease expiry/reclaim, stale-token rejection,
  bounded attempts, dead letters and publish-success/ack-failure redelivery.

### Flutter platform adapter testing
- Every Flutter plugin adapter MUST have unit tests for its own mapping, validation,
  error translation and resource lifecycle. A type-only assertion or test of an in-memory
  fallback does not prove the platform adapter works.
- Prefer injecting a narrow plugin port or using the plugin's supported platform-interface
  test seam. Do not make unit tests depend on a developer's physical device or live network.
- Where a package invokes native platform APIs, add device/emulator integration coverage
  for each platform the package claims to support. Exercise the real plugin registration
  and platform channel, not only a mocked MethodChannel.
- Keep native integration tests separate from fast package unit tests. Use deterministic
  setup and cleanup, isolated app data, bounded timeouts and explicit platform capability
  checks; never infer support on an OS from a successful Dart-only test.
- Connectivity tests MUST control the platform/plugin event source and MUST NOT depend on
  public internet availability. File and preference tests MUST verify persistence through
  the real platform implementation. Secure-storage tests MUST verify round-trip and deletion
  without printing or asserting on secret values in logs.
- Record platform, OS/runner, Flutter and Dart versions in compatibility evidence. A missing
  runner or unsupported upstream plugin platform is an explicit coverage gap, not a pass.
- Keep reusable adapter packages free of generated host boilerplate solely for CI. Place
  device-backed test sources under `.github/integration_tests/<package>/` and generate
  temporary host projects in the runner when a committed example host is not a product goal.
  Keep the test host's dependency graph explicit and pin upstream plugin versions when the
  compatibility claim depends on a particular implementation.

Use fake clocks and deterministic IDs instead of sleeps. Do not use real network services in unit tests.
In-memory fakes cannot prove database transaction or cross-process locking semantics; add adapter
integration tests for those guarantees.

## Validation workflow

Run checks from the package being changed. Inspect its SDK constraints and path dependencies;
do not assume the repository root is a Dart workspace.

~~~
cd packages/<package>
dart format --output=none --set-exit-if-changed .
flutter pub get
flutter analyze
flutter test
~~~

Use dart test for pure Dart packages that do not depend on Flutter. For UI changes, run widget tests.
For host changes, validate the complete host workspace and relevant target platform. If a command
cannot run, report the exact limitation. Never claim tests, analysis, builds or CI passed unless
they were actually run and observed.

Before opening a PR:
1. Review the full diff for generated noise and unrelated changes.
2. Verify public exports and package dependency direction.
3. Run formatter, analyzer and targeted tests.
4. Update docs/changelog when public behavior changes.
5. State unrun checks and known limitations clearly.

## Documentation requirements

Distinguish implemented and tested behavior, implemented but unvalidated behavior, proposed work,
and deprecated behavior. For each public contract explain purpose, ownership, inputs/outputs,
lifecycle, failure modes, compatibility and security considerations.

Avoid claims such as durable, atomic, exactly once, secure or production ready without stating
the concrete conditions and adapter guarantees. Use relative links and update the Docs index.

## Pull request expectations

A PR should include problem/motivation, scope/non-goals, architecture/API decisions, compatibility
and migration impact, failure/recovery/security considerations, exact validation results,
documentation updates and intentionally deferred work. Keep unrelated refactors separate.

## Agent operating rules

1. Inspect current branch and latest target branch before editing.
2. Read this file and target-package guidance.
3. Trace public contracts and call sites before changing an API.
4. Prefer a complete vertical slice over speculative rewrites.
5. Never invent test output, CI status, file contents, branch state or PR state.
6. Treat .env as sensitive; use .env.example for placeholders and variable names.
7. Never add secrets, credentials, private keys or production data to source, fixtures, logs or docs.
8. Keep the user informed of branch, files changed, PR link and validation status.


## Localization and internationalization rules

- Treat localization (translated user-facing messages), internationalization (locale-aware behavior), locale identity, regional preferences and translation operations as related but distinct concerns.
- Reuse the canonical optional `alhambra_localization` capability when it is introduced. Before creating locale enums, locale providers, translation maps, formatting helpers, delegates or catalog loaders, inspect that package and its migration guidance.
- Do not create module-local global locale singletons/providers or flat string-map translation engines as new implementations. Migrate existing implementations additively and preserve compatibility until consumers and tests are verified.
- The application host owns supported-locale policy, effective-locale resolution, persistence, runtime switching and composition of the catalogs for the modules it actually ships.
- Keep module translation catalogs independently owned and optional. A product that does not include a module must not load or depend on that module's translations.
- Keep `alhambra_core` UI-independent and keep `alhambra_ui` presentation-only. Neither package may require a localization runtime merely to render. Prefer host-provided localized labels and standard Flutter localization context at UI boundaries.
- Keep plugin API/runtime independent of ARB parsing, translation loading and localization lifecycle. Any future plugin catalog contribution must be an optional host-composed contract, not an implicit runtime dependency.
- Use generated ARB/ICU-compatible message resources for static catalogs; do not assemble grammatical sentences from translated fragments. Validate placeholders, plural/select semantics and key parity.
- Preserve BCP 47 language, script and region information. Define deterministic fallback; never silently collapse script-specific locales such as `zh-Hans` and `zh-Hant`.
- Locale, timezone, currency, measurement system, calendar and legal/business jurisdiction are separate settings. Never infer one from another.
- Design and test RTL and bidirectional text behavior explicitly; translating strings alone does not establish RTL support.
- Keep domain entities and domain error messages locale-neutral. Localize stable error codes/structured data in the application or presentation layer.
- Add translation completeness, generated-code drift, locale fallback, formatting, accessibility and RTL regression tests as the shared capability matures.
- When migrating legacy localization, trace imports, providers, persisted preference keys, generated files, settings UI and module consumers. Do not delete a legacy implementation until compatibility and migration evidence is recorded.


### Federated localization catalog ownership
- Store static translation resources beside the module that owns the user-facing concept; do not grow one application-wide ARB file with module-specific keys.
- Use a module-local ARB directory (for example, `modules/<module>/lib/src/l10n/arb/` or `packages/<package>/lib/src/l10n/arb/`) and a module-local `l10n.yaml`. Use a unique generated localization class name per module.
- The module owns source ARB files, message descriptions, placeholder types, plural/select semantics, supported-language coverage and generated delegate API. Generated code must remain in that module's source tree and must not be hand-edited.
- The application host owns the selected/effective locale and composes only delegates from modules included in that product. A product must not import or load catalogs for capabilities it does not ship.
- The host must explicitly handle locale coverage differences. Every composed delegate must support the host's effective locale, or be wrapped by a tested fallback adapter that maps to that module's declared fallback. Never assume Flutter's generated delegate automatically falls back across arbitrary module locale sets.
- Keep shared/common shell messages in the host or a genuinely shared capability; do not duplicate common keys into every module. Shared terminology is governed centrally as terminology metadata/glossary, not by centralizing all translated strings.
- Module catalogs must use stable, module-scoped key namespaces and ICU placeholders/plurals/selects. Avoid sentence-fragment concatenation and runtime string-map engines.
- Translation completeness is measured per module and locale. A locale may be supported by the host while a particular optional module has incomplete coverage; expose that status and apply the documented fallback.
- Keep dynamic/remote translation delivery out of the static ARB path. It requires a separate versioned, validated, cache-aware optional capability and must not silently override generated catalogs.
- During migration, keep legacy maps/providers behind compatibility facades until imports, persisted preference behavior, widget call sites and tests have been migrated.


## Package architecture debt baseline

- Keep the package architecture checker enabled; never remove or broadly weaken a rule to make CI green.
- The exact-signature migration baseline at `scripts/architecture/package_architecture_baseline.json` is temporary debt tracking, not an exemption policy.
- New issue signatures must fail CI. When an issue is fixed, remove its stale signature from the baseline in the same change; stale entries are intentionally reported as failures.
- Never add a new baseline signature solely to silence CI. Fix the owning package or obtain explicit architecture review with a documented, narrowly scoped migration decision.
- Prefer fixing imports and dependency declarations in the owning package; do not create central dependency shims or duplicate capability packages.
- Run `python scripts/architecture/check_packages.py --strict` for a full zero-debt audit; normal CI uses the baseline-aware gate until the baseline is empty.

## Root host dependency hygiene

- Treat `alhambra/` as a transitional host. Every local path dependency must resolve to a checked-in package manifest inside this repository and be justified by an actual import or generated-code contract.
- Never commit path dependencies to absent, planned, sibling-checkout, or machine-specific package directories. Optional capabilities must remain optional and be composed through existing plugin contracts.
- When removing an obsolete dependency, prune its exact architecture-baseline signature in the same change; do not create replacement stubs or central shims merely to satisfy package resolution.


### Secure-storage platform evidence
- For `alhambra_data_secure`, validate the actual Numou tenant envelope through
  `FlutterSecureStoreAdapter` on Android Keystore and iOS Keychain using the
  native integration harness under
  `.github/integration_tests/alhambra_data_secure/`.
- The native harness must verify persistence after external host-process
  termination and relaunch, then remove its namespaced test record.
- Fake-backed unit tests and adapter recreation alone do not establish native
  persistence. Device-lock accessibility, reinstall and backup/restore remain
  separate claims and must not be marked passed unless explicitly tested.
- Never print test secret values, include them in assertion diagnostics, or
  upload secure-store contents as CI artifacts.


## Secure envelope format and recovery

- Follow `Docs/SECURE_STORAGE_RECOVERY_M11.md` when changing the Numou tenant credential envelope.
- Treat the envelope version as a storage-format version distinct from API contract versions.
- Fail closed on malformed, incomplete or unsupported records and preserve the original bytes; never auto-delete, reset or rewrite credentials after decode failure.
- Keep deserialization errors typed and free of secret material. Never log serialized envelopes or tokens.
- Add explicit versioned fixtures and interrupted-migration tests before introducing a new envelope version. Do not invent legacy formats or speculative migrations.


## Secure-storage configuration and upgrade policy

- Keep `alhambra_data_secure` as a thin optional adapter over the shared `SecureStore` contract; platform policy belongs to the consuming host.
- Follow `Docs/SECURE_STORAGE_CONFIGURATION_POLICY_M10.md` for Android backup exclusions, iOS Keychain accessibility/synchronization, failure handling and plugin-upgrade gates.
- Inject an explicitly configured `FlutterSecureStorage` instance into `FlutterSecureStoreAdapter`; do not silently add app-wide manifest, entitlement, backup or biometric policy inside the adapter.
- Treat secure-store read/decryption errors as failures, not as an empty session. Do not silently reset/delete credentials or enable destructive reset-on-error behavior.
- Revalidate exact upstream API/options and migration behavior against the locked plugin version before upgrades. Never claim backup, device-lock, reinstall, cross-device migration or hardware-backed guarantees without corresponding platform evidence.

## Atomic/composite UI and core/presentation boundaries

- Classify each reusable UI component as atomic, composite or domain/page composition.
- Atomic components implement one visual or interaction responsibility. They receive typed values and caller-owned callbacks; they do not own business rules, persistence, authorization or workflow state.
- Composite components assemble atomic components and neutral layout primitives into a domain-aware reusable pattern. They may render domain read models, but must not duplicate domain policy or own authoritative state transitions.
- Domain/page compositions assemble composites into workflows and responsive screens in an optional capability UI package or application host.
- Keep shared design-system packages domain-neutral. Promote a component there only when multiple independent capabilities need the same semantics and behavior; do not move domain-specific composites into the shared UI package merely because they look reusable.
- Separate pure domain/core logic from UI: core owns values, invariants, policies, lifecycle and ports and must not import Flutter, Riverpod, routing, localization, storage plugins, provider SDKs or UI packages.
- Optional UI packages may depend on core public APIs. Core must never depend on UI. Hosts compose selected core/UI packages and inject state management, routing, localization, responsive layout, authorization and concrete adapters.
- Widgets render state and emit caller-owned intents. They must not execute payment, posting, approval, authorization or persistence operations.
- Keep packages capability-oriented rather than creating one package per widget. Test core policies independently from atomic/composite widget behavior.

