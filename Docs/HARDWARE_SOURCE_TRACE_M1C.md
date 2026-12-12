# Hardware Source Trace M1c

Status: **repository-tree inventory captured; full source graph execution and runtime-consumer trace remain blocked/pending** (2026-12-12).

## Scope and evidence boundary

This milestone uses the current `main` Git tree after M1a (#284) and M1b (#286) merged. The recursive Git tree confirms 50 Dart files across the two legacy hardware paths: 25 under `modules/hardware/` and 25 under `modules/commerce/hardware/`. The paths form 25 same-relative-path pairs, plus the nested `ky_print_recipe` package files only under the shared-looking tree.

This is a repository-tree inventory, not a claim that the M1a Python scanner completed. The Package Architecture Guardrails workflow run associated with the M1a pull request remained queued when checked, and its run had no uploaded artifacts. Therefore no checkout-generated edge list, unresolved-reference count, or route/provider graph is asserted here. Re-run the workflow on an available runner and attach its JSON/Markdown artifacts before using scanner output to authorize any migration.

## Paired source inventory

The following same-relative-path pairs are present in both trees:

| Relative path | Initial ownership risk to verify |
|---|---|
| `barcode/screens/barcode_scanner_screen.dart` | Legacy screen and route consumers; device API coupling |
| `barcode/screens/batch.dart` | Batch workflow and caller ownership |
| `barcode/widgets/barcode_scanner.dart` | Scanner UI versus device-neutral scan event contract |
| `cash_drawer/screens/cash_setting_screen.dart` | POS-only settings and authorization boundary |
| `cash_drawer/states/cash_settings_provider.dart` | Legacy state/provider registration and persisted keys |
| `cashdrawer/models/cashdrawer.dart` | Device DTO versus domain/payment state |
| `cashdrawer/screens/cashdrawer_setting_screen.dart` | POS terminal workflow and navigation |
| `keyboard/screens/keyboard_home.dart` | App-specific keyboard shortcuts/presentation |
| `keyboard/states/shortcut.dart` | Persisted shortcut schema and provider consumers |
| `keyboard/utils/keyboard_shorcut.dart` | Utility API and typo-preserving import compatibility |
| `printer/screens/printer_setting_screen.dart` | POS settings and device adapter ownership |
| `printer/screens/printer_setting_screen2.dart` | Duplicate/alternate screen consumers |
| `printer/services/printer_setting.dart` | Settings persistence and platform integration |
| `printer/states/printer_settings_provider.dart` | Provider registration and persisted keys |
| `receipt/models/receipt.dart` | Product/order/payment domain ownership; do not move into hardware |
| `receipt/models/receipt_template.dart` | Receipt presentation/data ownership and serialization |
| `receipt/utils/receipt_template.dart` | Rendering/template API and duplicate behavior |
| `scanner/models/scanner_setting.dart` | Persisted device settings schema |
| `scanner/screens/scanner_setting_screen.dart` | Navigation and settings consumer |
| `scanner/screens/scanner_setting_screen_old.dart` | Legacy route/import references before retirement |
| `scanner/services/scanner_service.dart` | Device lifecycle and actual platform integration |
| `scanner/states/hardware_provider.dart` | Cross-domain provider and relative-import resolution |
| `scanner/states/scanner_settings_provider.dart` | Settings provider and persisted keys |
| `scanner/widgets/scan_button.dart` | UI callback contract versus scan command ownership |

The shared tree additionally contains:
- `modules/hardware/ky_print_recipe/lib/ky_print_recipe.dart`
- `modules/hardware/ky_print_recipe/test/ky_print_recipe_test.dart`

The nested package is not mirrored under Commerce. Its public API was previously inspected and is a calculator starter, not a printer integration. Do not infer a printer capability from its name.

## Trace conclusions and constraints

1. Same relative paths are useful comparison pairs, not proof of equal content or behavior. The prior M1b source inspection established that identical text can resolve relative Product and HRIS/supervisor imports into different trees.
2. Relative imports must be resolved from each actual source file. A textual comparison alone cannot establish the target dependency.
3. The next full graph must capture, for both trees:
   - Dart `import`, `export`, `part` and `part of` edges;
   - nested `pubspec.yaml` runtime/dev/override path dependencies;
   - unresolved local references and package-file references;
   - route and provider registration candidates, with file/line evidence where possible.
4. The lexical scanner cannot prove runtime reachability. Generated sources, conditional imports, reflection, string-based deep links, dynamic provider registration and serialization/persisted keys require explicit manual tracing.
5. GitHub code search or a missing search result is not proof that a symbol has no consumers. Before retirement, inspect all repository consumers and tests plus route names/deep links, generated outputs, settings keys and stored data.
6. No production Dart source is moved, deleted, rewritten or re-exported in M1c.

## Required next actions

- Obtain a successful run of `.github/workflows/package-architecture.yml` on `main` and retain the source dependency graph artifact.
- Filter the graph to the two hardware prefixes while retaining cross-boundary edges (especially imports into Product, HRIS, approval, persistence and shared packages).
- Compare both path trees by content and resolved dependency targets; report exact matches, changed files, unresolved references and route/provider candidates separately.
- Trace settings serialization keys and actual consumers before choosing a portable slice.
- Only then select one bounded M2 extraction with compatibility facades/tests. Keep device drivers optional and preserve the existing Alhambra plugin API/runtime seam.

## Validation

- GitHub recursive tree inventory: **completed**; 50 Dart files identified (25 per legacy path).
- Same-relative-path inventory: **completed**; 25 path pairs identified.
- M1a scanner execution/artifact: **not available**; the checked workflow run was queued and exposed no artifacts.
- Runtime route/provider/persistence consumer trace: **not completed**.
- Production source migration: **intentionally not performed**.
