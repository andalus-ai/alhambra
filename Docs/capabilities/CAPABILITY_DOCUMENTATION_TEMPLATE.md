# Capability documentation contract

Use this template when a capability has an independently meaningful owner, adoption boundary or lifecycle. It is a documentation aid, not a requirement to create a new package or plugin. For a small adapter or presentation contribution, keep the README proportionate and mark irrelevant sections **N/A** with a short reason.

Copy this file into the capability's canonical documentation directory as `README.md` or a focused contract document, then replace every prompt. Keep one canonical source for each contract and link to it from package/module READMEs.

## 1. Identity and status

- **Capability:** `<stable capability name>`
- **Owner:** `<canonical package/module/team>`
- **Kind:** `domain capability | application capability | adapter | presentation contribution | vertical composition | shared primitive`
- **Status:** `proposed | experimental | implemented | verified | deprecated | retired`
- **Last verified:** `<date and commit/release, if applicable>`

Explain what the capability enables in a host product. Status must describe evidence, not aspiration: implemented does not mean production-ready; verified must link to relevant tests or platform evidence.

## 2. Responsibility and boundaries

### Owns

- <domain concepts, policies, commands, read models, UI contribution or adapter responsibilities>

### Does not own

- <neighboring responsibilities delegated to canonical capabilities or the host>

### Canonical owners and reuse

| Concern | Canonical owner | Contract consumed | Notes |
|---|---|---|---|
| <shared concept> | <package/module> | <public API/port/event> | <why this is reused> |

State why any intentionally new ownership cannot be met by configuration, composition, extension or a compatibility adapter. Do not duplicate domain models or persistence ownership.

## 3. Layers and component composition

Describe the dependency direction and keep the layers independently usable where appropriate.

| Layer | Responsibility | Public surface | Depends on |
|---|---|---|---|
| Core/domain | <rules, entities, policies, use cases> | <types/ports> | <neutral contracts> |
| Application/integration | <orchestration, commands, queries, events> | <services/handlers> | <core + injected ports> |
| Atomic UI | <domain-neutral primitives, e.g. status pill, field, chart primitive> | <widgets/tokens> | <design system only> |
| Composite UI | <domain-near forms, reports, workflows, panels> | <composed widgets> | <atomic UI + public application contracts> |
| Adapter | <device/storage/network/platform bridge> | <adapter API> | <shared port + platform SDK> |

Document which layers are optional. UI must not become the owner of business rules, persistence or authorization. Core/domain code must not import Flutter widgets, app routes, global providers or concrete host services.

For UI contributions, show at least one composition path from atomic primitives to a domain-near composite. A host must be able to consume core/application contracts without adopting the default UI when that is a supported use case.

## 4. Public contracts

- **Package/import entry points:** <stable public barrels; no private src imports>
- **Commands and queries:** <inputs, outputs, validation and error semantics>
- **Events:** <name, version, producer, consumer, delivery/idempotency semantics>
- **Data contracts:** <DTOs, identifiers, serialization and schema ownership>
- **Extension points:** <supported extension mechanisms>
- **Compatibility:** <API/schema/event versioning and guarantees>

Link to detailed API schemas or ADRs when needed. Never publish secrets, tenant/customer data or internal implementation details as contracts.

## 5. Dependencies and optionality

| Dependency | Required or optional | Reason | Boundary / version constraint |
|---|---|---|---|
| <capability/package> | <required/optional/dev-only> | <why> | <public contract and constraint> |

List reverse dependencies or known consumers when they affect migration safety. Required dependencies must be genuinely necessary to the capability's minimum useful behavior. Optional adapters and UI packages must not become transitive requirements of neutral foundations or unrelated product profiles.

## 6. Host composition and lifecycle

Explain how a host selects and composes the capability.

- **Registration/discovery:** <host-owned mechanism; reuse the existing plugin API/runtime/host if applicable>
- **Injected ports/services:** <identity, tenant scope, authorization, persistence, clock, IDs, network, navigation, localization>
- **Configuration:** <required settings, defaults and validation>
- **Activation:** <resources acquired and failure/rollback behavior>
- **Deactivation:** <idempotent cleanup, subscriptions, tasks and registrations>
- **Unavailable/unsupported state:** <behavior when optional dependencies or hardware are absent>

Include a minimal composition example or link to a runnable example. Do not claim plugin readiness unless versioned contracts, host composition, lifecycle cleanup and conformance tests are present. Plugins are trusted compiled code; do not imply sandbox isolation.

## 7. Data ownership, security and failure behavior

- **Source of truth:** <capability/host-owned store>
- **Tenant and identity scope:** <trusted source and propagation rules>
- **Authorization:** <server/domain enforcement; UI visibility is not authorization>
- **Persistence and transactions:** <transaction boundaries, constraints, migrations>
- **Events and side effects:** <outbox/idempotency/replay behavior where applicable>
- **Failure and recovery:** <timeouts, partial failure, retry policy, manual recovery>
- **Sensitive data:** <classification, minimization, retention and logging restrictions>

Mark sections N/A when the capability has no data or side effects. Never claim exactly-once delivery, cross-process safety or durable recovery without implementation and adapter-level evidence.

## 8. Localization and accessibility

- **Locale ownership:** <module-owned catalogs, shared terms and host composition>
- **Fallback and RTL:** <supported behavior>
- **Accessibility:** <semantics, focus, keyboard/screen-reader behavior>
- **Formatting:** <locale-aware dates, numbers, currencies and units>

Link to the canonical localization guidance instead of copying repository-wide rules.

## 9. Platform and responsive support

State support per package/adapter and distinguish code compilation from verified runtime behavior.

| Target | Supported? | Verification | Limitations |
|---|---|---|---|
| Android | <yes/no/partial/N/A> | <test/device/CI evidence> | <known gaps> |
| iOS | <yes/no/partial/N/A> | <test/device/CI evidence> | <known gaps> |
| Web | <yes/no/partial/N/A> | <browser/build evidence> | <known gaps> |
| Desktop | <yes/no/partial/N/A> | <OS/build evidence> | <known gaps> |

Describe mobile-first interaction and layout behavior, then desktop/web adaptations. Do not infer native plugin support from a successful Dart test or web build.

## 10. Verification and operational evidence

| Layer | Required evidence | Command / workflow | Result |
|---|---|---|---|
| Unit/domain | <invariants and edge cases> | <exact command> | <date/result/link> |
| Contract/integration | <ports, adapters, serialization, events> | <exact command> | <date/result/link> |
| UI/accessibility | <responsive states, semantics, interactions> | <exact command> | <date/result/link> |
| Platform | <real plugin/device/browser evidence> | <exact command/workflow> | <date/result/link> |
| Architecture | <dependency direction, ownership, reuse> | <exact command> | <date/result/link> |

List observability, health/readiness, metrics and support runbooks only when relevant. Separate tests run with fakes/mocks from tests against real platform adapters and persistence.

## 11. Adoption and examples

- **Minimum adoption:** <smallest supported capability set>
- **Optional enhancements:** <UI, adapters, integrations>
- **Host prerequisites:** <configuration and ports>
- **Runnable example:** <path/link>
- **Known consumers:** <verified package/app consumers>

Provide one concise example of composition and link to complete runnable examples rather than embedding large code samples here.

## 12. Compatibility, migration and retirement

- **Current API/schema version:** <version or N/A>
- **Compatibility policy:** <supported range and breaking-change process>
- **Migration path:** <steps, data migration and rollback>
- **Deprecated surfaces:** <surface, replacement and date>
- **Removal criteria:** <consumer inventory, migration evidence and release boundary>

Preserve compatibility facades where needed. Do not remove an old implementation until imports, exports, routes, persisted formats, generated code and consumers have been traced and migrated.

## 13. Open decisions and evidence gaps

| Question / gap | Impact | Owner | Exit criterion |
|---|---|---|---|
| <unresolved item> | <risk> | <owner> | <measurable evidence> |

Keep proposals, implemented behavior and verified behavior visibly distinct. A blank section is not proof that a concern does not apply; use N/A with a reason.
