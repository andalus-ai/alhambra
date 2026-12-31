# Architecture and dependency guidance

Applies repository-wide. Canonical technical decisions remain in `Docs/architecture/` and capability contracts.

## Product identity and ownership

Alhambra is a neutral, reusable Flutter UI and extension foundation. It owns presentation primitives, design tokens, responsive layouts, generic host-composition contracts, plugin APIs/runtime and optional infrastructure adapters. It is not an agent runtime or product-specific application.

- Alhambra owns reusable UI, extension contracts, plugin lifecycle and presentation infrastructure.
- Andalus owns agent runtime, orchestration, execution, policy and backend capabilities.
- Wayang owns low-code/workflow authoring semantics and product-specific studio/console composition.
- Cifr UI owns coding-agent workspace, editor, diff, terminal, chat and coding-specific flows.
- Dependency direction is from downstream product applications into Alhambra. Alhambra must not import, name or infer behavior from downstream products.

Do not add product-specific routes, screens, domain aggregates, services or default plugin bundles to neutral packages.

Cache ownership review: complete the M24 candidate review before proposing consumer migrations or broad lint rules. M26 records all 64 candidate dispositions; distinguish generic Cache from Database, KeyValueStore, SecureStore, FileStore, OfflineQueue and LocalRecordStore contracts. See [M26 full source trace](../architecture/CACHE_CONSUMER_SOURCE_TRACE_M26.md). Do not infer runtime consumers from lexical imports or `.clear()` matches. Original review note:  do not treat lexical cache-symbol matches as runtime consumers. Trace concrete implementations, composition roots, entity ownership and every query/clear path before migration. See [M25 cache consumer source trace](../architecture/CACHE_CONSUMER_SOURCE_TRACE_M25.md); generic cache namespaces do not partition unrelated persistence engines such as ObjectBox.

## Ownership layers

Classify each change as one of:

1. **Neutral foundation:** minimal framework primitives and extension contracts; no business-domain vocabulary, aggregates or workflows.
2. **Shared infrastructure:** optional, domain-neutral contracts/adapters reusable across unrelated capabilities, such as persistence, networking, localization, device and observability infrastructure.
3. **Domain capability:** independently selectable business functionality owning its domain rules and use-cases, with optional adapters and UI contributions.
4. **Product/application:** deployable composition selecting capabilities, profiles, integrations and product-specific workflows. The host is the composition root.

A domain owns business meaning and invariants. A capability is an independently selectable unit that may span domain, application, infrastructure-adapter and presentation packages.

## Dependency rules

- Keep `alhambra_core` small and independent of Flutter where practical.
- Keep `alhambra_profile` pure Dart and policy-only. Hosts inject configuration and effective capability identifiers; profiles do not read environment state, own secrets, grant authorization or replace plugin lifecycle.
- Keep `alhambra_ui` presentation-only. Rendering must not require identity, workspace persistence, search, networking, analytics, AI or a service locator.
- Put contracts at neutral boundaries and concrete adapters in optional packages or the owning application.
- Prefer injected interfaces, DTOs and callbacks over foundational dependencies.
- Keep package dependencies acyclic and optional infrastructure genuinely optional.
- Keep `alhambra_numou` optional and transport-reusing: reuse existing networking and identity integration; do not add a second HTTP stack or identity model. Add capability adapters only against verified Numou REST contracts.
- Keep domain packages independent of product frameworks, transport clients, persistence engines and service utilities. Express cross-boundary behavior as narrow domain-owned contracts or policies.
- Keep transport-specific error classification, localization and safe user-facing copy in the application/adapter layer. Domain errors fail closed and never expose raw exception text, credentials, request payloads or infrastructure diagnostics.

## Host composition

- The deployable application is the composition root. Optional host lifecycle composition may delegate to runtime coordinators but must not duplicate plugin lifecycle semantics.
- Register only compiled plugin/layout contributions the host intends to ship. Product plugin bundles do not belong in generic loaders.
- Keep RouterDelegate, RouteInformationParser, browser-history policy and route-to-runtime resolution in the application host. `alhambra_ui` must not depend on Flutter Router policy or plugin runtime.
- Route restoration is read-only. Unknown/deactivated destinations render unavailable; they must not dispatch actions or silently select unrelated features.
- Runtime registration selects compiled implementations; it is not downloaded arbitrary Dart execution.
- Keep compiled activation independent from filesystem discovery. Public startup metadata must not require `dart:io`; filesystem scanning belongs behind conditional platform adapters.
- Layout capabilities express compatibility, not authorization, licensing or security. Preserve explicit user choices while compatible and use deterministic fallback behavior.
- Persisted navigation preferences are host-owned convenience state, partitioned by trusted scope, versioned and revalidated against the live registry. They never establish membership or authorization. Reuse the shared KeyValueStore and existing adapters rather than introducing another storage abstraction.

## Public API and persistence compatibility

Treat exports, constructors, enum values, serialized fields, callbacks and lifecycle semantics as public API.

- Prefer additive, source-compatible changes. Document migration for breaking changes.
- Do not silently change defaults, ordering, retry behavior or failure semantics.
- Keep transport DTOs, persistence entities and product domain aggregates out of shared UI APIs.
- Do not move state/codec code into a reusable package until golden fixtures cover the existing serialized schema and recovery semantics.
- Preserve persisted error fields and test both new writes and decoding of previous snapshots.
- Keep canonical golden fixtures with the pure-Dart owner; host compatibility tests consume those fixtures. Retain forwarding exports until downstream import migration is verified.

## Optional hardware

Device integrations are optional host/device adapters, never mandatory dependencies of neutral foundations or non-POS profiles. Keep vendor SDKs, transport, discovery, pairing, platform permissions and credential storage outside generic UI/plugin contracts.

- Cash drawer operations require trusted host authorization validated by the adapter and an auditable operation.
- Scanner adapters expose explicit lifecycle/resource release; printer adapters use host-issued idempotency keys.
- Do not consolidate legacy hardware files until imports, owners, routes, providers, generated code, persisted settings and consumers have been traced.

## Canonical references
- [Cache consumer inventory M24](../architecture/CACHE_CONSUMER_INVENTORY_M24.md)
- [Cache source inventory M23](../architecture/CACHE_SOURCE_INVENTORY_M23.md)
- [Cache ownership consumer audit M22](../architecture/CACHE_OWNERSHIP_CONSUMER_AUDIT_M22.md)

- [Neutral foundation and capability boundaries](../architecture/NEUTRAL_FOUNDATION_AND_CAPABILITY_BOUNDARIES_M1.md)
- [Application host composition](../APPLICATION_HOST_COMPOSITION.md)
- [Foundation architecture baseline](../FOUNDATION_ARCHITECTURE_BASELINE.md)
- [UI component composition model](../architecture/UI_COMPONENT_COMPOSITION_MODEL_M0.md)
- [Package architecture guardrails](../PACKAGE_ARCHITECTURE_GUARDRAILS.md)
- [Package API compatibility governance](../PACKAGE_API_COMPATIBILITY_GOVERNANCE.md)
