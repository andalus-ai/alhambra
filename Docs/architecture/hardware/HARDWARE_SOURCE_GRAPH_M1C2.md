# Hardware Source Graph M1c2

Status: **hardware-scoped lexical source trace completed against current `main` tree** (2026-12-12). This is a targeted API-backed inventory using the same literal Dart directive and registration-marker patterns as `scripts/architecture/source_dependency_graph.py`; it is not a claim that the full-repository CI scanner ran.

## Scope and method

- Base tree: `main`, Git tree `a88e0038f66a35695c4e66f33cecfb53612b97d1`.
- Included all Dart files under `modules/hardware/` and `modules/commerce/hardware/`.
- Read all 50 source files and resolved relative URI targets against the complete recursive Git tree.
- Compared Git blob IDs for exact-content identity.
- Counted lexical route/provider markers using the same patterns as the repository scanner.
- Did not infer runtime reachability from source text. This does not replace a checkout run of the full scanner, Dart analyzer, route/provider runtime tracing, or persistence-key inspection.

## Results

| Evidence | Result |
|---|---:|
| Dart files in the two trees | 50 |
| Mirrored same-relative-path pairs | 24 |
| Mirrored pairs with identical Git blob content | 24 / 24 |
| Distinct exact-duplicate blob groups | 23 |
| Paths represented by those duplicate groups | 48 |
| Additional unpaired files | 2 (`ky_print_recipe` library and test) |
| Literal import/export/part URI edges | 116 |
| Relative URI edges | 22 |
| Relative URI edges resolving to an existing file | 16 |
| Relative URI edges with no exact target in the current tree | 6 |
| Files with lexical provider markers | 10 (5 in each tree) |
| Files with lexical route markers | 0 |

There are 23 duplicate blob groups rather than 24 because the two cash-drawer screen pairs share the same blob with each other, creating one four-path group. Identical blobs prove byte equality only; they do not prove equivalent behavior after resolving imports from different directories.

## Relative import trace

| Source path | Relative URI | Resolved target | Result |
|---|---|---|---|
| `modules/commerce/hardware/barcode/screens/barcode_scanner_screen.dart` | `../widgets/barcode_scanner.dart` | `modules/commerce/hardware/barcode/widgets/barcode_scanner.dart` | exists |
| `modules/commerce/hardware/barcode/widgets/barcode_scanner.dart` | `../../../../services/barcode_services.dart` | `modules/services/barcode_services.dart` | missing |
| `modules/commerce/hardware/keyboard/screens/keyboard_home.dart` | `../states/shortcut.dart` | `modules/commerce/hardware/keyboard/states/shortcut.dart` | exists |
| `modules/commerce/hardware/printer/screens/printer_setting_screen.dart` | `../states/printer_settings_provider.dart` | `modules/commerce/hardware/printer/states/printer_settings_provider.dart` | exists |
| `modules/commerce/hardware/printer/screens/printer_setting_screen2.dart` | `../states/printer_settings_provider.dart` | `modules/commerce/hardware/printer/states/printer_settings_provider.dart` | exists |
| `modules/commerce/hardware/receipt/models/receipt.dart` | `../../../product/models/product.dart` | `modules/commerce/product/models/product.dart` | exists |
| `modules/commerce/hardware/receipt/utils/receipt_template.dart` | `../../../ecommerce/cart/models/item.dart` | `modules/commerce/ecommerce/cart/models/item.dart` | missing |
| `modules/commerce/hardware/scanner/screens/scanner_setting_screen_old.dart` | `../states/scanner_settings_provider.dart` | `modules/commerce/hardware/scanner/states/scanner_settings_provider.dart` | exists |
| `modules/commerce/hardware/scanner/states/hardware_provider.dart` | `../../../hris/approval/states/supervisor_provider.dart` | `modules/commerce/hris/approval/states/supervisor_provider.dart` | missing |
| `modules/commerce/hardware/scanner/states/hardware_provider.dart` | `../../cashdrawer/models/cashdrawer.dart` | `modules/commerce/hardware/cashdrawer/models/cashdrawer.dart` | exists |
| `modules/commerce/hardware/scanner/states/hardware_provider.dart` | `../../printer/services/printer_setting.dart` | `modules/commerce/hardware/printer/services/printer_setting.dart` | exists |
| `modules/hardware/barcode/screens/barcode_scanner_screen.dart` | `../widgets/barcode_scanner.dart` | `modules/hardware/barcode/widgets/barcode_scanner.dart` | exists |
| `modules/hardware/barcode/widgets/barcode_scanner.dart` | `../../../../services/barcode_services.dart` | `modules/services/barcode_services.dart` | missing |
| `modules/hardware/keyboard/screens/keyboard_home.dart` | `../states/shortcut.dart` | `modules/hardware/keyboard/states/shortcut.dart` | exists |
| `modules/hardware/printer/screens/printer_setting_screen.dart` | `../states/printer_settings_provider.dart` | `modules/hardware/printer/states/printer_settings_provider.dart` | exists |
| `modules/hardware/printer/screens/printer_setting_screen2.dart` | `../states/printer_settings_provider.dart` | `modules/hardware/printer/states/printer_settings_provider.dart` | exists |
| `modules/hardware/receipt/models/receipt.dart` | `../../../product/models/product.dart` | `modules/product/models/product.dart` | missing |
| `modules/hardware/receipt/utils/receipt_template.dart` | `../../../ecommerce/cart/models/item.dart` | `modules/ecommerce/cart/models/item.dart` | missing |
| `modules/hardware/scanner/screens/scanner_setting_screen_old.dart` | `../states/scanner_settings_provider.dart` | `modules/hardware/scanner/states/scanner_settings_provider.dart` | exists |
| `modules/hardware/scanner/states/hardware_provider.dart` | `../../../hris/approval/states/supervisor_provider.dart` | `modules/hris/approval/states/supervisor_provider.dart` | missing |
| `modules/hardware/scanner/states/hardware_provider.dart` | `../../cashdrawer/models/cashdrawer.dart` | `modules/hardware/cashdrawer/models/cashdrawer.dart` | exists |
| `modules/hardware/scanner/states/hardware_provider.dart` | `../../printer/services/printer_setting.dart` | `modules/hardware/printer/services/printer_setting.dart` | exists |

## Six unresolved local targets

1. Both barcode widget copies target `modules/services/barcode_services.dart`, which is absent from the current tree.
2. The Commerce receipt-template copy targets `modules/commerce/ecommerce/cart/models/item.dart`. The tree contains `modules/commerce/cart/models/item.dart` instead; the source import is not updated to that path.
3. The shared hardware receipt-template copy targets `modules/ecommerce/cart/models/item.dart`; the current tree contains the Commerce cart model at `modules/commerce/cart/models/item.dart`.
4. The Commerce hardware provider targets `modules/commerce/hris/approval/states/supervisor_provider.dart`; no matching `supervisor_provider.dart` exists in the tree.
5. The shared hardware provider targets `modules/hris/approval/states/supervisor_provider.dart`; no matching `supervisor_provider.dart` exists in the tree.
6. The shared receipt model targets `modules/product/models/product.dart`. The corresponding Product model currently exists at `modules/commerce/product/models/product.dart`, which is why the byte-identical Commerce copy resolves while the shared-tree copy does not.

These are lexical path-resolution findings, not proof that each source is currently compiled or imported by a host. Confirm consumers and intended replacement paths before editing. Do not "fix" them by inventing forwarding imports or moving domain models.

## Provider and route registration candidates

The lexical provider markers occur in these ten mirrored files:

- `cash_drawer/states/cash_settings_provider.dart`
- `keyboard/states/shortcut.dart`
- `printer/states/printer_settings_provider.dart`
- `scanner/states/hardware_provider.dart`
- `scanner/states/scanner_settings_provider.dart`

Each appears under both `modules/hardware/` and `modules/commerce/hardware/`. No route markers were detected in the 50 files. This does not prove the screens have no routes: routes may be registered in host files, generated files, string-based navigation, or dynamically.

## Ownership and implementation findings

- Both `scanner/services/scanner_service.dart` copies are byte-identical StreamController shells. `initializeScanner`, `startScanning`, and `stopScanning` are empty; `dispose` only closes the stream. This is not a functioning device adapter.
- Both `scanner/states/hardware_provider.dart` copies depend on Riverpod and a supervisor approval provider, and aggregate printer/cash-drawer/scanner settings. Their approval import currently resolves to a missing file. `_saveSettings` is a placeholder. This is legacy terminal/application orchestration, not a product-neutral hardware contract.
- The receipt model imports Product and declares payment/receipt data inside the hardware tree. Receipt, Product, Order and Payment domain ownership must remain with their respective business capabilities; hardware adapters should accept already-rendered output.
- The receipt-template helper currently returns an empty string and imports a missing CartItem path. It is not a usable canonical receipt renderer.
- `ky_print_recipe` is the only nested package under `modules/hardware/`; its manifest has no printer/device dependency and its public library exports a `Calculator.addOne` starter. It must not be treated as a printer package.
- The ten provider-marker files are legacy Riverpod registrations, not plugin registrations. No new provider registry or module manager is warranted.

## Migration decision

Do not consolidate the mirrored files wholesale. The safest first extraction candidate remains a new, narrow, vendor-neutral device port contract behind the existing `examples/commerce_pos_hardware_plugin/` seam, but only after verifying the example's current public API and consumers. Do not extract the current `hardware_provider.dart`, receipt models, settings screens, or stub ScannerService as a canonical shared package.

Before M2:
1. Trace actual import/export consumers and host routes for each candidate.
2. Decide whether the missing barcode, supervisor and CartItem paths are dead legacy code or stale references; record the authoritative replacement where one exists.
3. Inspect serialization and persisted setting keys in both provider trees.
4. Add compatibility tests for any import path retained during migration.
5. Validate a host composition without Riverpod globals or legacy application providers.

## Validation and limitations

- GitHub tree and blob identity checks: completed against the recorded main tree SHA.
- Source text reads: completed for all 50 Dart files in scope.
- Hardware-scoped lexical URI and registration scan: completed; results above.
- Full repository scanner command and its unit tests: not executed in a checkout.
- Dart analyzer, Flutter tests, runtime route discovery and persisted-settings tracing: not executed.
- Production Dart source changes: none.
