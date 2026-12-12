# Module Inventory and Dependency Audit M1

Status: **inventory baseline; source-level dependency closure remains in progress** (2026-12-12).

This report records the current repository inventory and evidence-backed organization risks before any bulk move or deletion. It distinguishes observed facts from questions that still require source-level tracing. A package manifest or directory does not prove Alhambra plugin readiness.

## 1. Repository inventory

The recursive Git tree for `main` contains 6,779 tracked blobs, including 4,723 under `modules/`. The module tree has 17 top-level families, 33 nested `pubspec.yaml` files and only three module-scoped `AGENTS.md` files (`commerce`, `project`, `project/ky_gantt`).

| Family | Tracked files | Provisional classification |
|---|---:|---|
| commerce | 1,621 | Domain capability family; split Product, Catalog, Cart, Checkout, Order, POS, channel and optional integrations by ownership |
| finance | 1,111 | Finance capability family; identify canonical financial core, currency/money and accounting ownership |
| project | 755 | Project capability family; preserve core, management, Gantt, Scrumboard, proposal and meeting boundaries |
| fnb | 572 | Vertical/product pack over shared Commerce/POS/Inventory capabilities |
| security | 230 | Optional security UI/device/integration adapters; client UI is not authorization |
| tools | 161 | Generic tools candidates mixed with application-specific tools |
| gallery | 88 | Mixed gallery/export/engine concerns; classify before extraction |
| dashboard | 41 | Optional presentation contribution, not a required host shell |
| hardware | 33 | Optional device adapter family; overlaps Commerce hardware tree |
| survey | 45 | Optional survey/question/rating capabilities |
| household | 29 | Domain/vertical candidate; ownership and consumers need tracing |
| distribution | 10 | Vertical candidate composing shared commerce, inventory, logistics and finance |
| common | 14 | Shared components; prove neutral ownership item by item |
| consul | 5 | Domain/vertical candidate; ownership and consumers need tracing |
| coffee | 3 | Vertical/product composition candidate |
| farmer | 3 | Vertical/product composition candidate |
| job | 2 | Domain/vertical candidate; ownership and consumers need tracing |

Counts include source, assets, metadata, generated files and documentation; they are not code-size measures.

## 2. Nested package inventory

There are 33 package manifests under `modules/`. These are Dart/Flutter package boundaries, not automatically plugins.

| Family | Packages observed | Findings |
|---|---|---|
| Commerce | `ky_cashier` | Commerce guidance explicitly classifies this nested package as a legacy standalone application, not an Alhambra plugin. Do not bundle it by default. |
| Common | `ky_avatar` | Minimal Flutter package; audit exports and consumers before assigning neutral UI ownership. |
| Dashboard | `ky_dashboard` | Optional presentation package candidate. |
| Finance | `acc_core`, `acc_gl`, `ky_accounting`, `ky_billing`, `ky_currency`, `ky_financial_core` | Several package names with sparse/inconsistent declared dependency edges. Trace real models, exports and consumers before defining canonical ownership. |
| F&B | `ky_fnb_core`, `ky_kitchen`, `ky_restaurant` | Kitchen and Restaurant depend on local `ky_fnb_core`; a useful initial seam, not yet proof of host/plugin readiness. |
| Gallery | `ky_exporter` | Export utility candidate with file-system/format dependencies; keep platform/file adapters explicit. |
| Hardware | `ky_print_recipe` | Optional receipt/device integration candidate; verify actual platform behavior. |
| Project | `ky_dashboard_project`, `ky_gantt`, `ky_meeting`, `ky_project`, `ky_project_core`, `ky_project_management`, `ky_proposal`, `ky_scrumboard` | Project/Management depend on local Project Core; other packages have different dependency shapes. Existing project AGENTS rules describe the intended host boundaries. |
| Security | `ky_face`, `ky_ktp`, `ky_otp`, `ky_pattern_lock`, `ky_photo_profile`, `ky_security`, `ky_token_verifier` | Mix of UI-only scaffolds and device/ML/secure-storage packages; platform integrations need adapter tests. |
| Survey | `ky_qna`, `ky_quisioner`, `ky_rating` | Distinct packages with overlapping question/rating concerns; compare public models and persistence semantics before consolidation. |
| Tools | `advanced_table` | Reusable UI package candidate; separate generic table contracts from app-specific menu manager. |

Other tracked module folders have no local package manifest and remain legacy source trees until a proper package/host boundary is demonstrated.

## 3. Existing plugin foundation and examples

The repository already has the intended generic foundation: `alhambra_plugin_api`, `alhambra_plugin_runtime`, `alhambra_plugin_host` and `alhambra_sdk`. Do not create a second plugin manager, manifest format, lifecycle coordinator or contribution registry.

Existing examples include `commerce_catalog_plugin`, `commerce_ordering_plugin`, `commerce_pos_plugin`, `commerce_pos_hardware_plugin` and `plugin_host_starter`. The Commerce examples use explicit local path dependencies on the plugin API/runtime. They demonstrate host-composed contribution seams, not extraction of the legacy Commerce implementation or production domain-service availability.

## 4. Exact-content duplicate candidates

Git blob SHA comparison across `modules/` found 76 groups with identical blob content (345 paths total). This is a candidate register, not 76 semantic duplicates: many groups are shared status placeholders, package metadata or starter artifacts.

| Candidate | Evidence | Safe next action |
|---|---|---|
| Commerce and top-level Hardware | Barcode, printer, scanner, receipt, keyboard and cash-drawer files have identical blobs in `modules/commerce/hardware/**` and `modules/hardware/**`. | Select one adapter owner only after tracing imports, platform constraints and consumers; preserve compatibility exports while migrating. |
| Commerce and Finance inventory | `inventory_item.dart`, `stockopname.dart` and `export_utils.dart` are identical across both trees. | Establish Supply Chain/Inventory as canonical owner if confirmed by consumers; avoid parallel inventory domain models. |
| Commerce Checkout | `checkout_panel.dart` and `ecommerce_checkout_panel.dart` have identical blobs. | Check whether the second path is an intentional compatibility alias before consolidation. |
| Status placeholders | Identical files named `status` occur across unrelated domain families. | Treat as placeholder artifacts, not evidence for a shared status enum/model. |
| Survey question UI | Question form/celebration widgets have exact copies within `ky_quisioner`. | Trace exports and call sites, then retain one canonical implementation with forwarding exports if needed. |

The Commerce README separately records duplicate catalog/checkout providers and cash-drawer settings screens as candidates. They still require current call-site and behavior review; this report does not claim they were removed.

## 5. Architecture findings

1. `modules/` is heterogeneous: source-only features, nested packages, legacy apps, UI contributions, vertical packs and platform/ML integrations coexist.
2. Package metadata is inconsistent. Sampled manifests span different Dart/Flutter constraints and versions; several are `0.0.1`, and publication policies differ. Build a per-package compatibility/release matrix before extraction.
3. Some useful seams already exist: Project Core/Management and F&B Core/Kitchen/Restaurant. Preserve and validate these rather than re-creating them.
4. Finance and some Project package relationships are not fully represented by manifest edges. Source import/export tracing is needed to determine actual coupling and duplicate domain types.
5. Hardware has two structural homes with exact duplicate files. Make hardware optional and establish one adapter owner.
6. `alhambra/` remains a transitional host, not a dependency for reusable capability packages.
7. Home/Admin/Workspace are reusable shells; Dashboard is an optional contribution.
8. Plugin metadata, capability availability and navigation visibility are not authorization. Hosts/backends own trusted identity, tenant scope and access checks.

## 6. Source-level follow-up required before physical moves

The Git tree, selected package manifests and existing guidance establish this inventory and exact-blob candidate list. A complete import/export/route graph still requires checkout-backed scanning and call-site tracing. Before deleting or moving any candidate:

- Generate a deterministic graph from Dart `import`, `export`, `part`, package manifests and path dependencies.
- Trace public barrel exports, constructors, serialized fields, route names/deep links, provider registrations and persisted keys.
- Classify edges as foundation, capability, adapter, vertical pack, legacy host or test/example.
- Separate exact-content matches from semantic duplicates and intentional compatibility aliases.
- Record owner, consumers, replacement, compatibility facade and removal criteria.
- Validate package resolution, formatting, analysis and tests in the real workspace.

No source files were moved or deleted in M1. Identical bytes and directory names alone are insufficient evidence for safe consolidation.

## 7. Next sequence

- **M1a — source graph automation:** emit module/package manifests, dependency edges, public exports, route/provider registrations and exact duplicate candidates as machine-readable artifacts.
- **M1b — first safe consolidation:** select one low-risk exact duplicate after consumer tracing; preserve compatibility imports and add regression tests.
- **M2 — host composition manifests:** typed host-owned product profiles and runnable Commerce-only, POS-only, Project-only and Project + Finance hosts.
- **M3 — capability extraction:** migrate one capability at a time without coupling neutral foundation packages to product code.

## 8. Acceptance criteria

- Every module family and nested package has an explicit provisional owner/status.
- Package manifests are distinguished from plugin implementations.
- Exact blob duplicates are separate from semantic duplication.
- No file is removed without import/export/route/serialization/consumer evidence.
- Hosts select capabilities without importing unrelated modules.
- Dependency graphs remain acyclic and Alhambra foundation packages remain product-neutral.
- Inventory counts are refreshed as migrations land.
