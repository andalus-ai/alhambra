# Hardware module family

modules/hardware is a legacy source tree, not a reusable package or a general-purpose hardware plugin SDK.

## Current topology

- modules/hardware contains legacy scanner, printer, cash-drawer, barcode, keyboard and receipt-related sources.
- modules/commerce/hardware contains a parallel Commerce/POS legacy tree with overlapping paths and different relative dependency resolution.
- modules/hardware/ky_print_recipe is a nested package whose current public entry point is a Calculator starter, not a receipt-printer SDK.
- examples/commerce_pos_hardware_plugin is the current architectural reference for Alhambra plugin composition: vendor-neutral ports injected by the host and a read-only device-status view.

## Ownership boundaries

- Generic device contracts must not depend on POS, Commerce, Product, HRIS, legacy Riverpod or application persistence.
- POS terminal settings and cash-session workflows remain optional POS contributions.
- Product, Order, Payment and receipt business data remain owned by their domain capabilities, not generic Hardware.
- USB/Bluetooth/network drivers and vendor SDKs belong in optional platform/device adapters.
- Cash-drawer actions require host authorization and audit. Scanner lifecycle must release resources. Print operations require host-issued idempotency keys.

## Migration status

The M1b/M1c audits intentionally did not move or delete production source. Matching relative paths or identical file content do not prove equivalent imports or behavior. Full checkout-backed dependency graph, route/provider registrations, persisted settings keys and downstream consumers are still required before choosing a compatibility facade or extraction.

- [Hardware ownership and consolidation M1b](../../Docs/HARDWARE_MODULE_CONSOLIDATION_M1B.md)
- [Hardware source trace M1c](../../Docs/HARDWARE_SOURCE_TRACE_M1C.md)
- [Commerce hardware rules](../commerce/AGENTS.md)

Do not add a mandatory hardware dependency to Alhambra foundation or Commerce. A host that does not need devices must be able to omit this entire capability.
