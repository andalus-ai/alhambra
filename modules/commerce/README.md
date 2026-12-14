# Commerce modules

Status: **migration baseline** (December 2026). This directory contains the
legacy application-facing commerce modules. It is not yet a set of independently
installable Alhambra plugins.

## Goal

Make each commerce capability a host-composed Alhambra plugin (or a capability
inside a deliberately composed commerce pack), while keeping Alhambra's generic
plugin API/runtime product-neutral. Plugins are trusted, compiled Dart code
selected by the application host; this directory does not imply arbitrary
download-and-execute support or sandboxing.

Read [Commerce plugin boundaries](../../Docs/COMMERCE_PLUGIN_BOUNDARIES.md)
before changing ownership or moving files.

- [POS package extraction map M15](../../Docs/COMMERCE_POS_PACKAGE_EXTRACTION_MAP_M15.md) — documents the 286-file POS source inventory, current dependencies and staged package boundaries.

## Current inventory

| Existing area | Current responsibility observed | Target owner |
|---|---|---|
| `product/` | Product workspace, product master UI, variants, categories, product setup, pricing and stock-related screens | Product capability; stock operations must move behind Supply Chain/Inventory contracts |
| `catalog/` | Product query/filter state for storefront catalog | Catalog capability; consume Product/Catalog contracts |
| `cart/` | Cart item presentation and cart state | Cart capability |
| `checkout/` | Checkout session, fulfillment selection, payment selection and order creation | Checkout orchestration; depend on Payment and Fulfillment contracts |
| `order/` | Order presentation, order workspaces, lifecycle and saved views | Order capability; POS-specific order adapters stay in POS |
| `channel/` | Sales-channel model and selector | Shared Commerce channel contract |
| `omni_channel/` | Cross-channel activity aggregation and action presentation | Omnichannel experience; consume capability contributions |
| `point_of_sales/` | POS cashier, terminal, experience, cart/checkout/payment behaviors | POS plugin/pack; no second source of truth for Product, Order, Payment or Inventory |
| `inventory/` | Stock, warehouse, purchase-order, stock-count and replenishment UI/state | Supply Chain / Inventory plugin, not Commerce domain ownership |
| `hardware/` | Legacy POS-facing peripheral settings and integration UI; overlapping source files also exist under `modules/hardware/` | Optional host-injected hardware ports and separately selected device adapters; see [M1b ownership audit](../../Docs/HARDWARE_MODULE_CONSOLIDATION_M1B.md) |
| `dashboard/` | Product/channel experience profiles, setup, recommendations and workspace administration | Commerce host/workspace composition UI; split reusable presentation from product configuration |
| `reports/` | Analytics dashboard and report presentation | Reporting/analytics contribution; query data from owning capabilities |
| `ky_cashier/` | Nested standalone legacy POS application with its own package manifest | Legacy app; evaluate separately and do not bundle by default |
| `payment_button.dart` | Payment action widget | Payment UI adapter; provider and transaction ownership remain external |

The current tree contains 1,618 files under `modules/commerce`. This is a
migration inventory, not a proposed package count. The exact duplicate-content
audit found duplicate catalog and checkout providers, a duplicate checkout
panel, duplicate cash-drawer settings screens under differently named paths,
and three identical POS `status` artifacts. See the migration register in the
architecture document.

## Rules for changes

1. Do not add new product/domain state to a UI widget or route builder.
2. Do not create a second Product, CartItem, Order, PaymentMethod, stock,
   customer or money model to make a plugin self-contained.
3. Keep plugin-facing DTOs and capability IDs stable, versioned and independent
   of Riverpod, GoRouter and the legacy `ky_core` feature API.
4. The host maps plugin navigation/view contributions to the existing screens;
   plugin packages must not own the host router or global app shell.
5. Capability availability is not authorization. Privileged reads/writes must
   be authorized by the owning backend.
6. Keep external payment credentials, accounting, inventory persistence and
   fulfillment execution in their owning services/adapters.
7. Do not delete or move a legacy file until import/reference searches, route
   compatibility checks and tests prove the replacement is complete.

## Suggested build order

- M1: inventory, ownership matrix, duplicate register and compatibility rules.
- M2: define versioned commerce capability contracts and a host adapter seam.
- M3: extract and runtime-integrate the read-only Catalog plugin example.
- M4: audit the legacy Product/Catalog seam and establish trusted host query
  requirements; implementation is gated on an owning tenant-scoped service.
- M5: Cart + Checkout + Order with explicit Payment/Fulfillment ports.
- M6: audit Cart/Checkout/Order host-service readiness and consolidate exact duplicates; keep route migration gated on real tenant-scoped services.
- M7: harden Checkout quote-expiry handling while host-owned Cart, Checkout, Payment, Fulfillment and Order services remain unavailable; service composition and route migration stay gated.
- M8: add the host-composed POS terminal plugin boundary; sale launch delegates to shared capabilities, while legacy cashier migration remains gated.

- [POS outbox consumer migration M20](../../Docs/COMMERCE_POS_OUTBOX_CONSUMER_MIGRATION_M20.md) — migrates identified POS production consumers to the canonical pure-Dart domain package while retaining tested legacy forwarding exports.

The POS offline-order outbox state, activity model and v1 codec are now owned by
the pure-Dart [Commerce POS domain package](../../packages/alhambra_commerce_pos_domain/README.md).
The [M18 persisted contract](../../Docs/COMMERCE_POS_OUTBOX_PERSISTED_CONTRACT_M18.md)
and M19 package tests protect the legacy schema and recovery behavior. Existing
source imports remain available as forwarding exports. The host still owns
snapshot persistence, encryption/key resolution, scheduling and network submission.

- M9: audit POS legacy behavior/data contracts; add optional scanner, printer and cash-drawer ports as a separate host-composed plugin. Legacy screen/provider migration and outbox key/corruption remediation remain gated.
- M10: split Inventory to its Supply Chain owner and retire legacy paths only after consumer migration.
- M11: packaging, compatibility matrix, example host composition and CI gates.

No module is considered an installable plugin until it has a stable plugin ID,
versioned capability requirements, explicit host contributions, lifecycle
cleanup, conformance tests and a host composition example.
