# Legacy Component Plugin Migration — M1

Status: **migration contract and contributor guardrails established**.

This milestone connects the 300-file `design_system/components/` inventory
from [the consolidation baseline](COMPONENT_MODULE_CONSOLIDATION.md) to
Alhambra's existing plugin architecture. It deliberately does not claim that
the legacy tree has been converted into packages or plugins.

## 1. Existing plugin reference

The merged Commerce Catalog example at
`examples/commerce_catalog_plugin` is the current reference pattern:

- implements `AlhambraPlugin` from `alhambra_plugin_api`;
- registers view and navigation contributions through `PluginContext`;
- receives a narrow read-only host port (`CommerceCatalogReader`);
- validates bounded results in a host adapter;
- tests activation, contribution cleanup, data validation and widget states;
- is selected by the host as compiled Dart code.

Use the reference implementation and the
[Plugin Developer Guide](PLUGIN_DEVELOPER_GUIDE.md). Do not introduce a
parallel `Module` lifecycle or route abstraction.

## 2. Why the legacy tree is not yet a plugin package

The following checks were repeated against the current main branch:

- `pubspec.yaml` at repository root: absent;
- `design_system/pubspec.yaml`: absent;
- the imported modules use multiple legacy module contract paths;
- some screens import product/application namespaces such as
  `package:kayys_components`, `package:kasir` and `package:syirkah`.

Therefore the tree cannot yet be treated as one independently resolvable
Flutter package. Adding a manifest at this point would either encode
unverified dependencies or conceal missing ownership boundaries.

## 3. Capability migration map

| Legacy group | Target contribution boundary | Required decision before extraction |
|---|---|---|
| `auth` | Optional sign-in/session UI plugin | Authentication provider and credential handling remain host-owned; no duplicate User aggregate |
| `account` | Optional profile/account presentation plugin | Consume identity/profile read models; remove password from presentation DTOs |
| `cart` + `checkout` | Separate Cart and Checkout plugins | Cart owns cart interaction contract; Checkout composes Cart, Pricing, Order and Payment ports |
| `billing` + `ecom/payment` | Payment-method/summary presentation contribution | Payment execution, settlement, wallet and provider credentials remain outside Alhambra UI |
| `category` + ecommerce category screens | Catalog/category contribution | Pick one canonical category read model and retain compatibility only for proven consumers |
| `chart` + dashboard gchart | Chart primitives plus Dashboard composition | Dashboard consumes chart APIs; chart package must not depend on dashboard |
| `bingkai` | Optional image-editing contribution | Identify native/platform dependencies and split editor engine from demo screens |
| `chat`, `content`, `diagram` | Independent optional contributions | Define host data/command ports and platform requirements before package creation |
| `ecom` | Legacy screen gallery/reference set | Classify each screen by owning capability; do not publish this folder as a monolithic plugin |

This map is a target ownership guide, not permission to delete or move source.
A folder is not automatically a package, plugin, or domain boundary.

## 4. Migration invariants

1. Product applications own domain models, persistence and business workflows.
2. Alhambra UI owns neutral widgets, design tokens and presentation contracts.
3. Alhambra Plugin API owns plugin and contribution contracts.
4. Alhambra Plugin Runtime owns activation and contribution cleanup.
5. The deployable host owns plugin instances, bundle selection and service
   adapters.
6. Widgets receive immutable presentation data and callbacks; they do not
   construct repositories, network clients, identity providers or database
   handles.
7. Capability declarations and UI visibility are never authorization.
8. Runtime composition selects compiled plugin implementations; it does not
   execute arbitrary downloaded Dart code.

## 5. Duplicate handling policy

The first candidates remain:

- `auth/models/user.dart` and `account/models/user.dart`: near-identical
  entities with credential-bearing fields and duplicated serialization.
  Do not pick either as canonical Alhambra identity. Replace both at the UI
  boundary with host-provided profile/session presentation models.
- `cart/cart.dart`, `checkout/cart_page.dart`, and
  `ecommerce/pages/cart/cart_page.dart`: distinct legacy implementations,
  including a placeholder. Consolidate around one Cart presentation contract,
  not by assuming all three screens are behaviorally equivalent.
- `billing/pages/payment_screen.dart` and `ecom/payment.dart`: overlapping
  payment screens with placeholder behavior. Keep a single reusable payment
  presentation contribution only after comparing user journeys; no payment
  processing moves into Alhambra.
- `chart/**` and `dashboard/widgets/gchart/**`: identify reusable chart
  primitives first; keep dashboard-specific compositions in Dashboard.

Before deleting a legacy file, search all imports/exports, route registration,
generated references, tests and downstream consumers. Preserve a forwarding
export only when it is source-compatible and has a real consumer.

## 6. Next milestones

### M2 — Establish package boundaries

- Inventory actual imports and external dependencies for each candidate.
- Select the first independently useful capability with a complete consumer
  path (recommended: neutral chart primitives or account/profile presentation).
- Create a package manifest only for that capability, with a verified acyclic
  dependency graph.
- Add public exports, tests and package CI; keep legacy paths intact.

### M3 — First legacy component extraction

- Adapt one small, non-domain component group to the reference plugin pattern.
- Add a host example and lifecycle/contribution cleanup tests.
- Demonstrate that the host can omit the plugin at compile time.

### M4 — Consolidate duplicate feature groups

- Migrate identity/profile, cart/checkout/payment, and chart/dashboard in
  separate compatibility-preserving steps.
- Remove old implementations only after consumer and host parity evidence.

### M5 — Retire legacy module conventions

- Remove old module registration and product-specific imports only after all
  consumers have migrated.
- Keep a migration matrix and deprecation window for public import paths.

## 7. Verification and limitations

This milestone is documentation and contributor-guardrail work. The
legacy `design_system/components/` tree has no package manifest, so Flutter
format/analyze/test commands cannot be truthfully reported for it. The
Commerce Catalog example's existing tests and workflow are evidence for the
reference plugin pattern, not proof that these legacy components compile.

No component source, package manifest, public API, route or runtime behavior is
changed by this milestone.
