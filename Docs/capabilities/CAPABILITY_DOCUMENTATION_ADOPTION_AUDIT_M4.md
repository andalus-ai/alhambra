# Capability documentation adoption audit M4

**Audit date:** 2026-12-21  
**Baseline:** repository `main` at the time of audit  
**Purpose:** establish a measured, low-risk adoption sequence for the capability documentation contract introduced in [M3](CAPABILITY_DOCUMENTATION_TEMPLATE.md).

This is a documentation-surface audit based on current capability landing pages, module-family READMEs and selected package READMEs. It is not a source-code architecture audit, package-readiness certification, test run or proof that every referenced implementation is current. A 404 for a package README means that path was not present at the audited `main` ref; it does not prove the package itself is absent.

## 1. Assessment method

Each surface is assessed using visible README evidence:

- **Strong baseline:** meaningful identity/ownership boundaries, dependencies or composition, and supporting links.
- **Partial:** useful guidance exists, but important contract areas are missing, distributed or mixed with milestone history.
- **Needs attention:** documentation is absent, stale, misleading, or overstates readiness.
- **Not applicable:** the surface is an index or organizational family, not an independently selectable capability; it should link to canonical contracts.

No numerical score is assigned because this documentation-only review cannot support that precision.

## 2. Capability landing-page inventory

| Capability landing page | Current evidence | Assessment | Next documentation action |
|---|---|---|---|
| [Foundation and composition](foundation/README.md) | Identifies neutral foundation owner, optionality and architecture/composition links. | Partial | Add public package/API map, dependency direction, host lifecycle, platform and verification evidence. |
| [Plugin API and runtime](plugin-runtime/README.md) | Names API/runtime/host ownership and trust boundary; links lifecycle, discovery, negotiation and navigation records. | Strong baseline | Add compact contract/version compatibility summary and one verified host example. |
| [UI, layouts, Home and Admin](ui/README.md) | Distinguishes reusable UI/shell from optional host-composed feature contributions. | Partial | Make atomic/composite layering explicit; link public entry points and responsive/accessibility evidence. |
| [Dashboard](dashboard/README.md) | Strong ownership separation; records current legacy defects and non-production status. | Strong baseline | Preserve candid status; add component layering and verified consumer/platform evidence after remediation. |
| [Commerce and POS](commerce/README.md) | Domain boundaries, host/plugin history and legacy migration links. | Partial | Add capability dependency matrix and current tests/platform evidence. |
| [Project](project/README.md) | Detailed ownership map and optional capability distinctions; records reserved Project Schedule. | Strong baseline | Add package/API status table and source availability caveat. |
| [Gantt](gantt/README.md) | Clear presentation-vs-host ownership, revision/idempotency semantics and interaction limits. | Strong baseline | Add dependency table, UI/core map and CI-linked platform evidence. |
| [Finance and Accounting](finance/README.md) | Financial truth boundaries, Money reuse, posting correctness and source topology. | Strong baseline | Add capability dependency matrix and evidence links per package/adapter. |
| [Identity, security and authorization](identity-security/README.md) | Names host/backend trust boundary and links security contracts. | Partial | Add decomposition, enforcement matrix, public contracts and conformance evidence. |
| [Platform adapters and SDK compatibility](platform-adapters/README.md) | Separates package analysis from native integration evidence. | Partial | Add per-adapter supported targets and actual device/browser evidence. |
| [Hardware and device integration](hardware/README.md) | Optional adapter ownership, current mobile scope and desktop/web gaps. | Strong baseline | Add adapter-to-port mapping and verification status per adapter. |
| [Workspace, persistence and recovery](workspace-recovery/README.md) | Identifies adapter-specific durability and links recovery/schema/backup contracts. | Partial | Add per-adapter source-of-truth, durability, recovery and test matrix. |

## 3. Module-family and product-composition surfaces

| Surface | Current evidence | Assessment | Next documentation action |
|---|---|---|---|
| [Module catalog](../../modules/README.md) | Explicitly describes `modules/` as heterogeneous and classifies capabilities, adapters, verticals and legacy areas. | Not applicable | Keep as navigation/classification only; link to capability contracts. |
| [Commerce family](../../modules/commerce/README.md) | Large legacy inventory, target owners, migration baseline and explicit non-plugin status. | Partial | Add package/status matrix only after source inventory is revalidated. |
| [Finance family](../../modules/finance/README.md) | Distinguishes family, primitives, capabilities, adapters and composition. | Strong baseline | Add per-capability lifecycle/status and evidence links. |
| [Mobility family](../../modules/mobility/README.md) | Clear package roles, implemented vs planned capabilities, reuse rules and migration history. | Strong baseline | Add dependency and platform evidence matrix. |
| [Mobility Ride](../../modules/mobility/ride/README.md) | Pure-Dart boundary, exclusions, compatibility, usage and verification commands. | Strong baseline | Add exact test/CI result and package version once verified. |
| [Passenger host](../../modules/mobility/passenger_app/README.md) | Describes extracted capabilities and app flow, but mixes a large screen inventory with historical product specification. | Partial | Keep host composition concise; move long history to a clearly named historical/product document without breaking links. |
| [Payment family](../../modules/payment/README.md) | Separates Payment, Wallet and Finance; links core/UI/provider adapter. | Strong baseline | Add version/status and concise host composition example. |
| [Payment Core](../../modules/payment/core/README.md) | Defines core ownership/exclusions and verification commands. | Partial | Add public entry points, contract version, dependency constraint and test evidence. |
| [Payment UI](../../modules/payment/ui/README.md) | Explicit atomic vs composite components and UI-only responsibilities. | Strong baseline | Add accessibility/localization and responsive verification evidence. |
| [Stripe Flutter adapter](../../modules/payment/adapters/stripe_flutter/README.md) | Clear provider/backend security boundary and limitations. | Strong baseline | Add supported platform matrix and real backend/device evidence before production claims. |
| [F&B family](../../modules/fnb/README.md) | Detailed package roles, ownership and caveat that packages are not automatically plugin-ready. | Strong baseline | Add dependency graph and platform/test evidence per package. |
| [Dashboard legacy module](../../modules/dashboard/ky_dashboard/README.md) | Candid defects, ownership boundaries, migration sequence and links. | Strong baseline | Treat as migration note until manifest, public barrel, fixtures and tests are corrected. |

## 4. Selected package README coverage

| Package path | Result at audited `main` | Finding |
|---|---|---|
| [`alhambra_plugin_api`](../../packages/alhambra_plugin_api/README.md) | Present | Detailed contracts exist; package README is lengthy and feature-history-heavy. Keep stable purpose/API concise and link milestones to architecture records. |
| [`alhambra_profile`](../../packages/alhambra_profile/README.md) | Present | Strong pure-Dart scope, host responsibilities, optionality and fail-closed behavior. Add version/platform/test evidence when verified. |
| `packages/alhambra_ui/README.md` | Not found | Confirm actual package directory and public entry point before creating docs. |
| `packages/alhambra_core/README.md` | Not found | Confirm actual package directory and public entry point before creating docs. |
| `packages/README.md` | Not found | A packages-root catalog is optional; prefer local package READMEs and existing indexes over a redundant index. |

A missing README path is not proof that the package itself is absent.

## 5. Adoption priorities

1. **Foundation, UI and plugin runtime:** clarify neutral package boundaries, atomic/composite UI layers, public plugin contracts and host lifecycle.
2. **Identity/security and workspace/recovery:** clarify trusted identity, authorization, tenant scope, data ownership, persistence guarantees and recovery.
3. **Commerce/POS and F&B:** add dependency/optionality matrices and host composition evidence; guard against duplicate Product, Order, Payment, Inventory, Finance, Restaurant and Kitchen ownership.
4. **Finance and Mobility/Payment:** add package status and adapter evidence while preserving Money, Wallet, Payment, Ride and host orchestration boundaries.
5. **Project/Gantt and Dashboard:** keep source availability and legacy readiness explicit; document UI/core boundaries and consumer evidence as packages are recovered or migrated.
6. **Platform adapters and hardware:** build per-adapter platform matrices from actual CI/device evidence.

This order reflects architectural leverage and documentation gaps, not a claim that implementation is ready.

## 6. Rules for applying the template

- Do not paste every M3 heading into every README. Keep landing pages concise and link to canonical detailed contracts.
- Use **N/A** with a reason; use **unknown/not yet verified** when evidence is missing.
- Separate **proposed**, **implemented**, **tested**, and **verified on target platform**.
- A planned capability is not a package; a package is not automatically a plugin; unit tests are not native platform evidence.
- Preserve source paths and inbound links. Do not mass-rename legacy docs.
- Keep family indexes organizational. Put durable contracts under the actual capability owner.
- Update this audit when a meaningful documentation migration lands; link the PR/commit and record what evidence changed.

## 7. Out of scope and next gate

This audit does not move/delete implementation code, create missing packages, declare plugin/production/platform readiness, infer test results from documented commands, or replace source-level dependency/import/consumer/persistence audits.

The next implementation batch should target foundation/UI/plugin-runtime documentation. Before editing those documents, inspect actual package manifests, public exports, tests, CI and consumers, then record only verified facts.
