# Hardware Module Ownership and Consolidation M1b

Status: **ownership audit complete; source migration intentionally gated** (2026-12-12).

## Decision

Do not merge or delete the two legacy hardware trees in this milestone. Their
Dart files have many exact-content matches, but their import paths are rooted
in different module contexts. Some files refer to Product, HRIS/supervisor
approval, providers and other relative dependencies. Identical text therefore
does not establish identical behavior or a safe forwarding-export target.

The intended reusable boundary already exists as a reference implementation in
`examples/commerce_pos_hardware_plugin/`: host-injected, vendor-neutral scanner,
receipt-printer, cash-drawer and read-only status ports. Keep the generic
contracts separate from POS-specific screens and vendor/platform adapters.

## Current topology

| Area | Observed state | Target treatment |
|---|---|---|
| `modules/hardware/**` | Legacy shared-looking source tree; no root package manifest | Audit by consumer and capability; do not assume it is a reusable package |
| `modules/commerce/hardware/**` | POS/Commerce legacy copy with overlapping file contents | Keep compatibility paths while POS consumers are migrated |
| `modules/hardware/ky_print_recipe/` | Nested package, but public API is currently a calculator starter | Do not treat as a printer SDK or production adapter |
| `examples/commerce_pos_hardware_plugin/` | Existing Alhambra plugin API/runtime example with injected scanner/printer/cash-drawer ports and read-only status view | Reuse as the architectural seam; keep vendor drivers outside the plugin |

## Evidence from source inspection

- `ScannerService` in both trees is a `StreamController` stub; initialize/start/stop contain no device integration.
- `hardware_provider.dart` is text-identical across the trees, but imports relative `hris/approval`, `cashdrawer` and `printer` paths. Those paths resolve to different trees. The implementation also remains coupled to legacy Riverpod and supervisor approval.
- `receipt/models/receipt.dart` is text-identical, but its relative Product import resolves to different Product trees. Receipt and payment domain ownership must not be moved into a generic device package.
- `cash_drawer/states/cash_settings_provider.dart` and `printer/states/printer_settings_provider.dart` contain incomplete legacy state/provider implementations. They are not safe canonical implementations to promote.
- The example plugin exposes immutable status snapshots and optional host-injected ports. Its current UI is read-only; the package does not include USB/Bluetooth/network drivers, discovery or concrete device adapters.
- `ky_print_recipe/lib/ky_print_recipe.dart` currently exports a calculator starter, not receipt formatting or a printer adapter.

GitHub code search did not return consumer matches for the selected legacy class names during this audit. That is not proof of no consumers. A checkout-backed full import/export/route/provider/persistence scan is still required before compatibility facades or deletions.

## Ownership rules

1. Device-neutral hardware contracts may be shared only when they are independent of POS, Commerce, Product, HRIS and application state.
2. POS settings and terminal-specific workflows remain optional POS contributions.
3. Vendor/platform integrations are optional host/device adapters; no universal hardware dependency is added to the Alhambra foundation.
4. Product, Order, Payment and receipt business data remain owned by their domain capabilities.
5. Cash drawer operations require host-issued authorization validated by the adapter and an audit trail. A UI flag or free-form string is not authorization.
6. Scanner adapters must expose explicit start/stop and release resources. Printer adapters must deduplicate using a host-issued print-job idempotency key.
7. Reuse the existing Alhambra plugin API/runtime and the reference plugin. Do not add another module manager, registry, manifest format or service locator.

## Migration sequence

- **M1b (this document):** classify both trees, inspect representative source, establish ownership and safety gates. No production source moved/deleted.
- **M1c:** run the M1a source graph on a checkout; enumerate imports/exports/parts, local path dependencies, route/provider registrations and unresolved references for both trees.
- **M1d:** trace generated files, persisted settings/JSON keys, deep links and consumers; select one portable slice with no domain-owner ambiguity.
- **M2:** implement one adapter/contract migration with compatibility tests and host composition. Remove legacy copies only after consumers have moved and compatibility evidence passes.

## Acceptance criteria for the first extraction

- Canonical ownership and consumers are enumerated for both paths.
- No imports from legacy Riverpod, GoRouter, `ky_core`, HRIS or persistence entities leak into the device-neutral contract.
- Old imports/routes remain supported through tested compatibility facades for the agreed deprecation window.
- Host adapter tests cover scanner start/stop/disposal, print idempotency and cash drawer approval validation/audit.
- A non-POS host can omit all hardware capabilities without adding a dependency or placeholder runtime.
- Formatter, analyzer, package tests and host-composition tests pass in the actual checkout.
