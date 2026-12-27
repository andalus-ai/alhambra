# Commerce capability family

Status: **legacy migration source with staged capability extraction**.

Commerce owns commercial intent and workflows. It does not own every capability involved in completing a sale. Product, Payment, Finance, Supply Chain, CRM, Workforce and Hardware retain their own domain and integration responsibilities.

## Canonical architecture and ownership

Read [Commerce ownership and consolidation M1](../../Docs/architecture/COMMERCE_OWNERSHIP_CONSOLIDATION_M1.md) and [Commerce source and dependency audit M2](../../Docs/architecture/commerce/COMMERCE_SOURCE_DEPENDENCY_AUDIT_M2.md) before moving, adding or deleting Commerce sources. M1 defines target ownership; M2 records source inventory, duplicate evidence, targeted source findings and migration gates.

## Current source areas

| Path | Current role | Target disposition |
|---|---|---|
| `product/` | Legacy Product management source | Product capability; verify canonical package/API before extraction |
| `catalog/` | Catalog browse/query presentation | Commerce Catalog |
| `cart/` | Cart UI and legacy state | Commerce Cart |
| `checkout/` | Checkout workflow and panels | Commerce orchestration over shared ports |
| `order/` | Order UI, lifecycle projections and POS integrations | Commerce Order |
| `channel/`, `omni_channel/` | Channel and cross-channel presentation | Commerce Channel / Omnichannel |
| `point_of_sales/` | Cashier and terminal experience | Optional POS composition |
| `inventory/` | Legacy stock/warehouse UI and state | Supply Chain Inventory; compatibility only |
| `hardware/` | Legacy POS peripheral sources | Optional Hardware ports/adapters; compatibility only |
| `reports/` | Commerce reporting presentation | Capability-owned reporting/read models |
| `dashboard/` | Workspace/setup presentation | Optional host composition |
| `ky_cashier/` | Nested standalone legacy application | Separate legacy app audit; not a plugin |
| `payment_button.dart` | Legacy payment action UI | Thin Payment UI contribution/compatibility adapter |

This is a source inventory, not a package count or plugin-readiness claim.

## Reuse-first rules

- Reuse Product/Catalog/Cart/Order contracts rather than creating POS-local models.
- Use `modules/payment` for payment contracts and provider execution.
- Use `modules/finance/ky_money` for exact Money semantics; Finance owns accounting, billing, cash management and financial records.
- Use `packages/alhambra_supply_chain_inventory_domain` and its application contracts for stock behavior. Do not add new stock mutations to legacy Commerce providers or dual-write.
- Use `examples/commerce_pos_hardware_plugin` as the host-injected hardware boundary reference. Device drivers remain optional adapters.
- Use existing `alhambra_commerce_pos_*` packages for extracted POS contracts; do not fork their state or persistence formats.
- Keep CRM/customer, identity, workforce, authorization, fulfillment and reporting records with their respective owners.

## Migration safety

Do not bulk-move or delete legacy files. Trace imports, exports, routes/deep links, providers, generated files, persisted keys/schemas and tests first. Preserve forwarding exports and route compatibility where necessary. Extract one independently testable vertical slice at a time.

See [POS contribution rules](point_of_sales/AGENTS.md), [Commerce local rules](AGENTS.md) and the [repository module rules](../AGENTS.md).
