# Hardware Compatibility and Consumer Trace M1d

Status: **source-level compatibility audit completed for the hardware subtree and selected in-repository consumers; repository-wide runtime reachability remains unproven** (2026-12-12).

## Scope

This audit follows M1c/M1c2 and inspects:
- all 50 Dart files under `modules/hardware/` and `modules/commerce/hardware/` at the current main tree;
- nested manifests and generated-source paths under `modules/hardware/`;
- hardware provider/model implementations and settings/persistence behavior;
- the existing `examples/commerce_pos_hardware_plugin/` host-injected seam;
- selected POS, Product, design-system and receipt UI files whose names or behavior indicate hardware consumption.

It is not a complete runtime call graph. GitHub code search returned no indexed results for the key symbols queried, so those empty results are not treated as proof of no consumers.

## Generated sources and package boundaries

- The recursive tree contains no `.g.dart`, `.freezed.dart`, generated source directory, or Dart `part` file under `modules/hardware/`.
- The only nested package manifest under `modules/hardware/` is `modules/hardware/ky_print_recipe/pubspec.yaml`.
- There is no standalone `pubspec.yaml` for either legacy hardware source tree; the trees are source-only legacy directories.
- The `ky_print_recipe` manifest declares only Flutter and flutter_test dependencies. Its public library exports `Calculator.addOne`, not a printer contract or printer driver.

## Persisted settings and serialization findings

The reviewed settings/provider/model sources do not establish a usable persistence contract:

- `hardware_provider.dart` calls `_saveSettings()`, but its implementation is a comment placeholder. The `CashSettingsNotifier` and `HardwareConfigNotifier` implementations are in-memory Riverpod state; `HardwareConfigNotifier` replaces list entries and uses `DateTime.now()` plus a literal `current_user` placeholder.
- The printer/scanner/cash-drawer providers contain legacy state-notifier declarations and approval calls, but the inspected hardware models do not define a stable JSON codec or persisted key schema.
- The hardware provider references `toJson()` and `copyWith()` on settings types, but the corresponding inspected model declarations do not implement those methods. Several constructor parameters are not retained as fields. Treat these as incomplete legacy source, not as a persistence API to preserve.
- No stable SharedPreferences/Hive/SQLite key, storage table, schema version, or migration contract was identified in the reviewed provider/model files. This is not evidence that no host elsewhere persists similarly named values; host-level storage consumers still need a repository-wide trace.

Therefore there are no verified persisted hardware keys that can safely be migrated or renamed from these source files. Do not invent a key migration or copy this provider state into a new plugin package.

## Routes, deep links and provider registrations

- The 50-file lexical scan found no route-registration marker in the hardware trees.
- Ten files contain Riverpod provider markers (five mirrored provider files in each tree). They are legacy state providers, not Alhambra plugin registrations.
- The hardware plugin example registers its own view and navigation contribution through the existing Alhambra plugin API. This is the intended composition seam; do not add another route registry or module manager.
- Absence of route markers in the hardware source tree does not rule out host-level routes, string-based navigation, generated route tables, or dynamic registration elsewhere. No route/deep-link retirement decision is made in M1d.

## Consumer and adjacent UI observations

| Location | Finding | Migration implication |
|---|---|---|
| `modules/commerce/product/states/barcode_provider.dart` | Imports `../../../services/barcode_services.dart`, which resolves to the missing `modules/services/barcode_services.dart` target. | A Product-side barcode provider is another stale consumer candidate; do not move it with generic hardware UI. |
| `modules/commerce/point_of_sales/cashier/experiences/touch_layout_profiles/grocery_scanner_touch_layout_profile.dart` | Describes a scanner-first POS layout profile but does not import either legacy hardware tree. | This is a POS presentation capability, not proof of a live scanner adapter. |
| `modules/commerce/point_of_sales/order/widgets/receipt_dialog.dart` | Renders a receipt from the POS Order model and does not import the legacy hardware Receipt model. | Keep receipt/order business data owned by POS/Order; printer ports should accept already-rendered output. |
| `design_system/components/ecommerce/raw/qr_scanner.dart` | Uses a separate QR scanner widget and upstream scanner package. | Separate legacy UI/device path; do not merge based on the word “scanner”. |
| `design_system/components/printer/print_setting.dart`, `printer_kitchen_setting.dart`, `settings/pages/receipt_setting.dart`, `ticket_printer.dart` | Separate printer/receipt presentation implementations; inspected imports do not reference the legacy hardware paths. | Require consumer tracing before consolidating or retiring these components. |
| `examples/commerce_pos_hardware_plugin/` | Provides optional host-injected scanner, printer, cash-drawer and read-only status ports; uses existing plugin API/runtime. | Keep this as the reference seam for the next vertical slice. |

## Existing plugin seam assessment

The example contracts already express the correct boundaries:
- scanner port exposes scan events and explicit start/stop;
- printer accepts already-rendered lines and a host-issued idempotency key;
- cash drawer open requires an approval reference that the adapter must validate;
- all device adapters are optional;
- status view is read-only and lifecycle cleanup is tested.

The example contains no vendor SDK, transport, device discovery, pairing, platform permission or credential adapter. It is not a production hardware driver and does not prove any device is operational.

## M1d decision

Do not move, delete or facade the mirrored legacy source trees yet. There is no verified persisted settings contract or hardware route identity to migrate. The old Riverpod providers, receipt model, barcode import and ScannerService are incomplete and should not become the canonical plugin API.

The next implementation slice should be a host-composition/adapter vertical slice using the existing `commerce_pos_hardware_plugin` contracts:
1. verify whether a real POS host composes the example plugin and identify its trusted host ports;
2. implement one concrete platform adapter behind an existing port, with explicit platform support and tests;
3. test scanner lifecycle or printer idempotency at the adapter boundary; do not add both device families at once;
4. keep cash-drawer authorization host-issued and adapter-validated;
5. retain legacy imports until all consumers and host routes are proven absent or migrated.

Do not introduce a generic `HardwareSettings` aggregate, shared receipt model, vendor registry, or duplicate plugin lifecycle system.

## Validation and limitations

- Current repository tree inspected for generated files, package manifests and hardware-related paths.
- Provider/model source inspected for storage, serialization and settings behavior.
- Selected POS/Product/design-system consumer files inspected.
- Full-repository AST/import call graph, exhaustive code-search consumer list, route/deep-link runtime trace, persisted host-storage scan, Dart analyzer and Flutter tests: not completed.
- Production Dart source changes: none.
