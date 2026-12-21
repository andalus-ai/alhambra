# M1-W Shared UI Primitive Compatibility and Migration

## Objective

Start resolving the legacy Accounting UI imports by reusing the existing public `packages/alhambra_ui` package. This is a compatibility migration, not a wholesale visual redesign. Financial domain presentation remains Accounting-owned; generic surface, control and layout primitives remain shared UI capabilities.

## First safe migration batch

Added a direct `alhambra_ui` path dependency to `modules/finance/ky_accounting/pubspec.yaml`:

```yaml
alhambra_ui:
  path: ../../../packages/alhambra_ui
```

Replaced the missing legacy `app_surface.dart` import and `AppSurface` widget with the public `AHSectionSurface` in these three files:

- `accounting/widgets/financial_report_pack_header_components.dart`
- `accounting/widgets/financial_report_pack_metric_components.dart`
- `accounting/widgets/financial_report_supporting_schedule_components.dart`

The mapped constructor arguments are exactly the neutral surface contract: `child`, `padding`, `backgroundColor` and `borderColor`. The report-pack widgets continue to own their layout, financial meaning, content, responsive breakpoints and color decisions. No financial calculations or persisted data changed.

The migration deliberately excludes `financial_report_panel_components.dart`: its legacy `AppSurface` call includes `elevated`, which has no equivalent in `AHSectionSurface`. It also excludes files that import several other missing legacy components; those should be migrated by their own semantic contracts rather than mixing unrelated replacements into this batch.

## Legacy symbol compatibility matrix

| Legacy symbol | Existing shared candidate | Disposition |
|---|---|---|
| `AppSurface` | `AHSectionSurface` | Direct match for non-interactive, non-elevated surfaces using child/padding/background/border. Three call sites migrated. Elevated and interactive variants remain separate. |
| `AppStatusPill` | `AHStatusPill` | Likely presentation match (label/color/icon/maxWidth), but verify exact defaults, constraints and status semantics at each call site before replacing. |
| `AppEmptyState` | `EmptyState` | Candidate for the observed title/message/icon use. Verify sizing, alignment, action behavior and accessibility before migration. |
| `AppSearchField` | `AHSearchField` | Candidate only when the caller can own a `TextEditingController`; verify clear, focus, submit and controlled-state behavior. |
| `AppActionButton` | `AlhambraButton` | Not a drop-in replacement: legacy variants include destructive and compact states; preserve loading, disabled and destructive styling. Add a neutral variant only if shared UI genuinely needs it. |
| `AppContentPanel` | `AlhambraCard` | Composition candidate, not equivalent: legacy title/subtitle/leading/trailing header layout must remain explicit and accessible. |
| `AppIconBadge` | `AlhambraBadge` / `AHMetricChip` | Not equivalent by default: badge dimensions, square icon treatment and semantic role differ. Inspect each call site. |
| `AppInfoRow` | No direct exported equivalent | A reusable neutral info-row may be warranted after collecting all label/value/icon/action variants. Do not emulate it with a misleading badge. |
| `AppMetricGrid` / `AppMetricGridItem` | Dashboard metric contracts exist, but no proven generic grid renderer | Keep finance metric calculations and labels in Accounting. Assess whether a neutral responsive metric layout belongs in `alhambra_ui` after inspecting all consumers. |
| `AppSelectField` / `AppSelectOption` | No direct exported equivalent | Requires a reusable form-field API with typed values, labels, validation, enabled state and accessibility; do not substitute an untyped menu. |
| `AppDialogActions` | `AlhambraDialogs.confirm` is not equivalent | Dialog action-row composition and host-specific dialog behavior remain at the caller/host boundary. |
| `AppTextCluster` | No direct exported equivalent | A simple title/subtitle composition can remain local until repeated neutral variants justify a shared component. |

## Constraints and non-goals

- No import from the transitional `alhambra/` app is introduced.
- No copy of legacy `App*` classes is created in Finance.
- No `elevated` behavior is discarded.
- No Finance metric, reconciliation, approval, close or report-pack domain model moves into shared UI.
- No new generic `helper.dart` or icon resolver is added in this milestone.
- The remaining unresolved imports are not claimed fixed; the refreshed scanner and package build are the source of truth.

## Validation

- Existing `packages/alhambra_ui/test/ah_surface_components_test.dart` already exercises `AHSectionSurface` custom background, border, radius and padding behavior.
- The Finance package workflow must validate dependency resolution, formatting, analysis and tests after this change. The latest preceding Finance package workflow failed at the repository-wide format gate (308 files reported as needing formatting), before analyzer or tests ran. This is an existing broad baseline issue, not a successful validation of the new dependency.
- Record the exact M1-W head workflow outcomes before merging. Do not claim package compilation until the analyzer and tests actually run successfully.

## Next gate

Continue with the status-pill and empty-state candidates as a separate bounded batch. Before replacing them, compare every constructor use and add tests for any semantic differences. Keep AppInfoRow, AppSelectField, AppMetricGrid, AppTextCluster and AppDialogActions as distinct design tasks.
