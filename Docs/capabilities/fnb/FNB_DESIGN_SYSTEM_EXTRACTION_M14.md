# F&B Unified Design-System Extraction — M14 Billing Empty-State Readiness

## Decision

Do not add a new shared empty-state component or migrate the Billing widgets in this milestone.

The source audit confirms that Billing's two widgets share a bordered, icon-led visual direction, but their layout contracts differ and the ky_billing package is not yet a usable package boundary. More importantly, the existing shared primitives already cover the visual building blocks: AHSectionSurface and AHIconBadge. The full-page EmptyState is not a drop-in replacement.

The safe next step is to restore and validate the Billing package boundary before changing imports or visual behavior. This is a deliberate implementation gate, not a claim that the Billing UI migration is complete.

## Source evidence

Inspected on current main:

- modules/finance/ky_billing/lib/billing/widgets/billing_empty_state.dart
- modules/finance/ky_billing/lib/billing/widgets/billing_invoice_empty_state.dart
- modules/finance/ky_billing/lib/billing/billing.dart
- modules/finance/ky_billing/lib/ky_billing.dart
- modules/finance/ky_billing/pubspec.yaml
- modules/finance/ky_billing/test/ky_billing_test.dart
- modules/finance/ky_billing/README.md
- packages/alhambra_ui/lib/src/states/empty_state.dart
- packages/alhambra_ui/lib/src/components/surfaces/ah_section_surface.dart
- packages/alhambra_ui/lib/src/components/badges/ah_icon_badge.dart
- packages/alhambra_ui/lib/alhambra_ui.dart
- packages/alhambra_ui/AGENTS.md
- modules/finance/AGENTS.md

### Billing widget contracts

BillingEmptyState is a configurable bounded surface:

- Required message; optional title, icon and caller-owned action.
- Caller-configurable padding, background/border/message/icon colors, icon background, border radius, text alignment and column alignment.
- Defaults to 16px padding, an 8px radius and a left-aligned composition.
- The current implementation hard-codes a light palette, including the title color.

BillingInvoiceEmptyState is a narrower invoice-filter empty result:

- Optional message with a default no-invoices-match-filters message.
- Centered receipt icon and message.
- 16px horizontal / 8px vertical margin, 24px inner padding, 48px icon container and 10px radius.
- The current implementation hard-codes white and light palette colors.

Both widget files are exported from the legacy billing.dart barrel. This confirms a public legacy export, not the complete set of runtime consumers. GitHub code search returned no usable consumer inventory in this audit session; that absence is not proof that no consumers exist.

### Existing shared contracts

- AHSectionSurface provides neutral surface chrome, theme-derived background/border defaults, caller overrides, radius and padding. The caller retains child layout and meaning.
- AHIconBadge provides neutral icon-in-container presentation with theme-derived defaults and caller overrides.
- EmptyState is a centered full-region composition with a fixed 56px icon, title, optional message and action. It does not preserve Billing's compact bounded layouts or configurable alignment/presentation contract.

The likely eventual migration is to compose AHSectionSurface and AHIconBadge directly inside the Billing-owned widgets, keeping invoice wording, alignment, action slots and other composition decisions in Billing. Do not add an AHEmptyState or another generic composite solely to wrap these two legacy widgets.

## Package-boundary blocker

The current ky_billing package is explicitly documented as an unready package shell:

- lib/ky_billing.dart exposes only a generated Calculator placeholder.
- pubspec.yaml declares only the Flutter SDK dependency; it does not declare alhambra_ui or the dependencies used by the legacy Billing implementation.
- billing.dart imports flutter_riverpod and exposes a large legacy Flutter/Riverpod barrel, but that barrel is not the package root's public API.
- The only current package test verifies the generated Calculator placeholder. It does not test either empty-state widget or Billing behavior.
- The package README warns against treating this source tree as a stable, installable Billing SDK and requires selective canonicalization rather than wholesale exposure.

Adding only an alhambra_ui dependency would not repair this package boundary. Guessing and declaring every dependency used by the legacy tree would also risk turning a transitional implementation into an accidental public SDK.

This aligns with modules/finance/AGENTS.md: nested packages need deliberate public barrels, accurate direct dependencies, migration guidance and tests; placeholder packages must not be treated as production capabilities.

## Ownership and migration plan

| Concern | Owner | Decision |
|---|---|---|
| Neutral bordered surface | packages/alhambra_ui | Reuse AHSectionSurface. |
| Neutral icon container | packages/alhambra_ui | Reuse AHIconBadge. |
| Full-page empty state | packages/alhambra_ui | Keep existing EmptyState; it is not a compact card replacement. |
| Invoice/no-result meaning and copy | Billing | Keep in Billing. |
| Optional action and callback | Billing caller | Keep caller-owned; shared UI must not navigate or authorize. |
| Alignment, dimensions and responsive composition | Billing UI | Preserve per-widget contract; test narrow widths and text scaling. |
| Package dependency and public API | Billing package maintainers | Resolve as a separate package-readiness gate before importing shared UI. |

## Required gates before source migration

1. Complete the Billing package readiness audit: direct imports, direct dependencies, package root barrel, actual host entry points and all downstream imports/exports.
2. Run the repository source dependency graph scanner and inspect its results manually. Do not interpret a failed or unavailable code-search index as a clean consumer graph.
3. Decide which Billing source tree is intended to be a supported package and which files remain transitional host/application code. Do not expose the monolithic billing.dart barrel wholesale.
4. Add focused widget tests for both existing public widget contracts before replacing their rendering:
   - optional icon/title/action and all alignment defaults;
   - invoice empty-result default/custom copy;
   - light and dark themes;
   - narrow width, long localized text and large text scaling;
   - semantic labels and caller-owned action behavior.
5. Add only the verified direct dependency on alhambra_ui after the package boundary is deliberate and resolvable.
6. Migrate the two Billing widgets to compose AHSectionSurface and AHIconBadge, retaining their existing public names and constructor compatibility.
7. Run formatter, package analyzer, focused widget tests and relevant architecture checks. Record exact results; no validation is claimed by this documentation-only milestone.

## Validation

- Recursive Git tree inspection completed on main with truncated=false.
- Inspected the source and package files listed above.
- Confirmed the shared primitives and their public exports.
- GitHub code search did not provide a usable complete call-site graph.
- No source implementation, package manifest, public API or test was changed.
- No local Flutter formatter, analyzer or test command was run.

## Next milestone

The next safe milestone is Billing package readiness and consumer-graph recovery, not another shared design-system component. Once the package boundary is real and tested, the UI migration should be a small direct composition of existing AHSectionSurface and AHIconBadge primitives.
