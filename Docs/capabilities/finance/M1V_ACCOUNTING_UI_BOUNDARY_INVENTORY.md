# M1-V Accounting UI Boundary Inventory

## Decision

Do not repair the Accounting package by rewriting the missing imports to paths under the transitional `alhambra/` application, copying those files into `ky_accounting`, or adding a dependency on the whole host application.

The supported direction is:

- Accounting-specific presentation and workflow composition stay with `ky_accounting` while that package remains a transitional mixed domain/UI package.
- Generic presentation primitives belong to the reusable `packages/alhambra_ui` package, not to a second private `widgets/ui` tree inside Finance.
- Host-only routing, navigation, dialogs that require host services, and app composition are supplied at the Alhambra host boundary.
- Accounting domain contracts and posting ports remain Flutter-independent.
- Reuse or extend existing `alhambra_ui` APIs only after comparing behavior, semantics, accessibility, theming and responsive behavior. Similar names are not proof of drop-in compatibility.

## Refreshed scanner evidence

Source: the successful **Finance dependency graph audit** run `49681301972`, artifact `finance-dependency-audit`, on merged commit `976ff371515ce838c9b05df9baf82a3982d1a1a9`.

| Finding | Count | Disposition |
|---|---:|---|
| Finance-touching unresolved literal edges | 58 | All enumerated below; not all are the same kind of defect. |
| Missing legacy `widgets/ui/*` imports | 44 | UI/host boundary migration; do not path-rewrite. |
| Missing `utils/helper.dart` imports | 13 | Shared icon-name resolver dependency; replace only after locating/defining the canonical UI contract. |
| Missing Accounting core model import | 1 | Corrected in this milestone to the existing model path. |
| Affected Dart source files | 31 | 30 presentation files plus one core port file. |
| Literal Project/Commerce → Finance optionality candidates | 0 | Lexical finding only; dynamic/host composition is outside scanner proof. |
| Resolved path-based package cycles | 0 | Does not prove absence of dynamic/runtime cycles. |

The 27 architecture scanner tests passed in the same workflow. The separate Package Architecture Guardrails workflow passed its architecture-checker unit tests but failed the repository-wide package inventory validation with 1,123 existing issues spanning missing/escaping path dependencies and undeclared imports in multiple areas (including Project, Survey, FNB and Security). Its dependency-graph generation steps were skipped. This failure is not evidence of a Finance scanner regression, but remains a repository-wide guardrail backlog.

## Corrected Accounting core import

`modules/finance/ky_accounting/lib/accounting/accounting_core/ports/exact_accounting_posting_transaction.dart` imported `exact_ledger_posting.dart` from the ports directory. The canonical type already exists at `accounting/accounting_core/models/exact_ledger_posting.dart` and is exported by the public `ky_accounting.dart` barrel. The import now targets `../models/exact_ledger_posting.dart`. No API or posting behavior changed.

## Missing legacy UI imports: 44 edges

The missing imports reference the following legacy symbols:

- `app_action_button.dart`: `AppActionButton`, `AppActionButtonVariant`
- `app_content_panel.dart`: `AppContentPanel`
- `app_dialog_actions.dart`: `AppDialogActions`
- `app_empty_state.dart`: `AppEmptyState`
- `app_icon_badge.dart`: `AppIconBadge`
- `app_info_row.dart`: `AppInfoRow`, `AppInfoRowIconStyle`
- `app_metric_grid.dart`: `AppMetricGrid`, `AppMetricGridItem`
- `app_search_field.dart`: `AppSearchField`
- `app_select_field.dart`: `AppSelectField`, `AppSelectOption`
- `app_status_pill.dart`: `AppStatusPill`
- `app_surface.dart`: `AppSurface`
- `app_text_cluster.dart`: `AppTextCluster`

Affected files:

- `accounting/screens/financial_report_management_measure_screen.dart`
- `accounting/widgets/financial_close_checklist_summary_components.dart`
- `accounting/widgets/financial_report_evidence_task_resolution_components.dart`
- `accounting/widgets/financial_report_exception_resolution_components.dart`
- `accounting/widgets/financial_report_export_context_components.dart`
- `accounting/widgets/financial_report_export_option_components.dart`
- `accounting/widgets/financial_report_export_readiness_components.dart`
- `accounting/widgets/financial_report_management_measure_components.dart`
- `accounting/widgets/financial_report_management_measure_dialog.dart`
- `accounting/widgets/financial_report_management_measure_release_checklist.dart`
- `accounting/widgets/financial_report_pack_header_components.dart`
- `accounting/widgets/financial_report_pack_metric_components.dart`
- `accounting/widgets/financial_report_panel_components.dart`
- `accounting/widgets/financial_report_statement_card_components.dart`
- `accounting/widgets/financial_report_supporting_schedule_components.dart`
- `accounting/widgets/reconciliation_detail_components.dart`
- `accounting/widgets/work_queue_saved_view_manager_filter_components.dart`

The package `packages/alhambra_ui` already exports neutral buttons, cards, badges, text fields, tables, dialogs, empty states, search fields, layouts and design tokens. It does **not** currently export the legacy `App*` classes above. The transitional host has its own theme surface implementation, but importing it from `ky_accounting` would reverse the intended dependency direction. The names therefore require a semantic mapping, not a mechanical replacement. In particular, report metric composition may be Accounting-owned, while generic visual containers and controls should be reusable Alhambra UI capabilities.

## Missing helper imports: 13 edges

All 13 source files import the nonexistent package-relative `../../../../utils/helper.dart`:

- `accounting/widgets/accounting_navigation_components.dart`
- `accounting/widgets/accounting_navigation_context_components.dart`
- `accounting/widgets/accounting_navigation_destination_menu_components.dart`
- `accounting/widgets/accounting_navigation_next_action_components.dart`
- `accounting/widgets/accounting_navigation_recent_view_components.dart`
- `accounting/widgets/accounting_navigation_role_preset_components.dart`
- `accounting/widgets/accounting_navigation_saved_view_components.dart`
- `accounting/widgets/accounting_navigation_section_navigator_components.dart`
- `accounting/widgets/accounting_navigation_work_queue_components.dart`
- `accounting/widgets/accounting_navigation_work_queue_detail_components.dart`
- `accounting/widgets/work_queue_saved_view_components.dart`
- `accounting/widgets/work_queue_saved_view_manager_edit_components.dart`
- `accounting/widgets/work_queue_saved_view_summary_chips.dart`

The concrete referenced utility observed in these navigation components is `getIconData(String)`, which converts persisted icon-name strings into Flutter `IconData`. Treat this as a presentation utility, not a Finance domain helper. Before adding it, search for other canonical icon-name resolvers and define behavior for unknown/future icon names; do not create a broad catch-all `helper.dart`.

## Next implementation gate

1. Inventory the exact call sites and behavior of all missing `App*` symbols, including constructor arguments, defaults, themes, responsive behavior and semantics.
2. Compare each generic primitive with the public `alhambra_ui` API and add only missing neutral capabilities there, with package-level widget tests and public exports.
3. Keep Accounting-specific report/metric composition in Accounting; do not move financial concepts into generic UI.
4. Move host-only navigation, routing or service-dependent dialog behavior behind injected callbacks/contracts at the host composition boundary.
5. Replace the 13 invalid helper imports with a narrow, tested icon resolver in the correct UI owner after repository-wide duplicate search.
6. Re-run the Finance dependency audit and package-specific Flutter analyze/tests. Do not claim the 44 UI imports are resolved until the scanner and package compilation both prove it.

No broad UI rewrite, package dependency addition, persisted-format change, or domain API change is authorized by this inventory.
