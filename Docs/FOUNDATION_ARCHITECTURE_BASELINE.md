# Foundation Architecture Baseline

Status: baseline proposal, derived from the repository tree and current architecture documentation.
Scope: package inventory, ownership boundaries, API maturity, compatibility policy, and architecture validation.
This document does not declare that source-level dependency checks or CI validation have passed.

## 1. Framework identity

Alhambra is a neutral Flutter application and UI foundation. It provides presentation primitives, design-system capabilities, application composition contracts, and optional extension infrastructure.

Product applications own domain models, business workflows, product identity, authorization decisions, backend integrations, and deployable composition.

Dependency direction:

`product application -> Alhambra public packages -> Flutter/platform foundations`

Alhambra packages must not depend on product repositories or infer product identity from application names, routes, workspace state, or domain models.

## 2. Verified package inventory

The following package manifests were present in the main-branch repository tree at the time this baseline was prepared. Responsibility groupings are provisional and must be checked against each package's implementation and dependency manifest before package moves or API changes.

### Application and public foundation
- `alhambra/` — standalone Community application / transitional host.
- `packages/alhambra_core`
- `packages/alhambra_api`
- `packages/alhambra_ui`
- `packages/alhambra_sdk`

### Plugin and extension infrastructure
- `packages/alhambra_plugin_api`
- `packages/alhambra_plugin_runtime`
- `packages/alhambra_plugin_host`
- `packages/alhambra_plugin_host_services`
- `packages/alhambra_plugin_test`

### Plugin installation, provenance and revocation adapters
- `packages/alhambra_plugin_install_filesystem`
- `packages/alhambra_plugin_install_sqlite`
- `packages/alhambra_plugin_provenance_sqlite`
- `packages/alhambra_plugin_revocation_postgres`
- `packages/alhambra_plugin_revocation_sqlite`

### Data and persistence
- `packages/alhambra_data`
- `packages/alhambra_data_file_local`
- `packages/alhambra_data_prefs`
- `packages/alhambra_data_secure`
- `packages/alhambra_data_sembast`
- `packages/alhambra_data_sqlite`

### Identity
- `packages/alhambra_identity`
- `packages/alhambra_identity_oauth`
- `packages/alhambra_identity_sqlite`

### Networking
- `packages/alhambra_network`
- `packages/alhambra_network_connectivity`
- `packages/alhambra_network_dio`

### Workspace, services and intelligence
- `packages/alhambra_workspace`
- `packages/alhambra_services`
- `packages/alhambra_intelligence`

### Lifecycle persistence and test support
- `packages/alhambra_lifecycle_file_store`
- `packages/alhambra_lifecycle_sqlite_store`
- `packages/alhambra_lifecycle_store_benchmark`
- `packages/alhambra_lifecycle_store_test`

### Adapters and examples
- `packages/alhambra_adapter_batik`
- `examples/plugin_host_starter`

This inventory is based on package manifests, not a claim that every package is production-ready or intended for publication.

## 3. Ownership rules

| Concern | Owner |
|---|---|
| Product identity, domain models and business workflows | Product application |
| Product authorization and access enforcement | Product application / backend |
| Reusable visual primitives and design tokens | Alhambra UI foundation |
| Generic shell, layout and navigation contracts | Alhambra |
| Plugin contracts and contribution models | Alhambra plugin API |
| Plugin activation and contribution lifecycle | Alhambra plugin runtime |
| Plugin selection and compiled bundle composition | Host application |
| Persistence/network/identity implementations | Optional adapters or host application |
| Marketplace distribution and remote executable delivery | Separate product/platform capability; not implied by compiled Flutter plugins |

Reusable widgets receive presentation data and callbacks. They must not instantiate product repositories, issue product-specific HTTP requests, or enforce security policy.

## 4. Dependency boundary rules

1. Core presentation packages depend only on Flutter and small presentation-safe foundation packages.
2. The base UI must not require identity, workspace persistence, search services, analytics, AI, or networking to render.
3. Optional integrations remain independently selectable.
4. Product-specific packages must not be imported by generic Alhambra packages.
5. Public contracts should depend on abstractions, not concrete persistence or transport implementations.
6. Plugin runtime selection among compiled contributions must not be described as arbitrary Dart download-and-execute.
7. Capability requirements describe UI compatibility, not authorization, licensing, or tenant access.
8. Dependencies must form a directed acyclic graph. Any cycle is an architecture defect to resolve, not to suppress.

## 5. Public API maturity policy

Use these maturity labels in package documentation and release notes:

- **Experimental** — may change without compatibility guarantees; consumers should isolate usage.
- **Stabilizing** — intended for wider adoption; changes require migration notes and focused review.
- **Stable** — compatibility commitments apply within the documented major-version policy.
- **Deprecated** — replacement and removal window are documented; do not introduce new consumers.

Initial classification is intentionally conservative:

| API area | Initial maturity |
|---|---|
| Core identifiers and foundational value types | Stabilizing pending compatibility review |
| Plugin lifecycle contracts | Stabilizing pending conformance review |
| UI contribution contracts | Stabilizing pending host integration review |
| Application profile and layout compatibility | Stabilizing |
| Composition persistence and recovery contracts | Stabilizing; adapter guarantees remain implementation-specific |
| Installation, revocation and recovery operations | Stabilizing; advanced operational surface |
| A2UI / declarative UI | Experimental until schema, security and compatibility conformance are demonstrated |
| Legacy AppKind-based layout path | Deprecated migration path where documented |

A package's current version number does not by itself establish API maturity. Stable status requires documented guarantees, tests, and release policy.

## 6. Dart and Flutter compatibility policy

- Record the supported Flutter release range and Dart SDK range in one repository-level compatibility document.
- Package-level SDK constraints must be valid for the package's actual language features and dependencies.
- A package must not claim compatibility with an SDK version that its dependencies or source cannot support.
- CI should test the minimum supported SDK and the current supported stable SDK where practical.
- Coordinated internal packages should use compatible constraints; do not blindly force identical lower bounds when a package has a legitimate narrower requirement.
- Document breaking SDK floor changes and package migration steps.

## 7. Required architecture checks

Add or maintain automated checks for:

- All package manifests are discoverable and valid.
- Internal package dependencies resolve to known packages.
- Dependency graph is acyclic.
- Core UI packages do not depend on optional identity, workspace, services, networking, persistence, or intelligence packages unless explicitly approved and documented.
- No package imports product repositories or product-specific domain packages.
- Public exports resolve and have corresponding API tests where appropriate.
- SDK constraints are consistent with the declared support policy.
- Examples and starter applications compile against public APIs.
- Architecture documentation references existing package paths.

Checks should report actionable package/path details. Avoid brittle text-only checks where dependency metadata or Dart analyzer information can be used.

## 8. Review workflow for package boundary changes

Before moving, splitting, merging, or renaming a package:

1. Inspect its manifest, source imports, exports, tests and consumers.
2. Identify public APIs and downstream usage.
3. Draw the before/after dependency edges.
4. Confirm the proposed graph remains acyclic.
5. Separate mechanical moves from behavioral/API changes.
6. Add migration notes for public API changes.
7. Run targeted package tests, analyzer, and relevant host/example tests.
8. Update the package inventory and architecture documentation in the same change.

Do not split packages solely to reduce line count or create nominally atomic modules. A package boundary should represent a cohesive responsibility and a useful dependency boundary.

## 9. Explicit non-goals

This baseline does not:
- Rename or delete existing packages.
- Move existing product workflows.
- Redesign the visual system.
- Introduce a new state-management dependency.
- Add remote executable plugin loading.
- Declare any package stable without conformance evidence.
- Claim that CI or the full test suite has passed.

## 10. Related architecture documents

Keep this baseline aligned with:
- [Alhambra UI Package Boundaries](ALHAMBRA_UI_PACKAGE_BOUNDARIES.md)
- [Application Host Composition Contract](APPLICATION_HOST_COMPOSITION.md)
- [Explicit Plugin Bundle Composition](PLUGIN_BUNDLE_COMPOSITION.md)
- [Developer Guidelines](DEVELOPER_GUIDELINES.md)

When these documents conflict, update them together and retain the ownership and dependency principles in this baseline.
