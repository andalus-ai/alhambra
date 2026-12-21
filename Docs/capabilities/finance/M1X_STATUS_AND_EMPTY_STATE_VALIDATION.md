# M1-X Status and Empty-State Shared UI Validation

## Scope

This milestone follows the repository-wide [Atomic, Composite and Domain-Specific UI Component Composition Model](../../architecture/UI_COMPONENT_COMPOSITION_MODEL_M0.md). `AHStatusPill` and `EmptyState` are atomic presentation primitives; Finance-owned status compositions remain in Finance.

Validate the existing neutral packages/alhambra_ui primitives before attempting to replace legacy Accounting UI symbols. This milestone is deliberately limited to package-level behavior and migration guardrails.

## Existing contracts inspected

- AHStatusPill accepts a caller-owned label and color, optional icon, padding, maximum width, opacity and border styling. It constrains width and ellipsizes the label. It does not decide what a status means or assign domain colors.
- EmptyState accepts a title, optional message, icon and caller-supplied action widget. It centers the content and exposes ordinary text and action semantics. It does not own navigation, authorization or domain workflows.
- Both components are already exported by the public alhambra_ui barrel.

## Validation added

packages/alhambra_ui/test/status_components_test.dart now covers:

- AHStatusPill label semantics in addition to its existing width/truncation test.
- EmptyState title, message, custom icon, accessible title and caller-owned CTA callback.
- EmptyState's minimal title-only form and default icon.
- Existing light/dark status primitive rendering and legacy compatibility checks remain in place.

## Migration decision

No legacy AppStatusPill or AppEmptyState call site is replaced in this batch. The M1-V inventory identifies missing imports, but the current evidence does not yet provide a complete per-call-site constructor and behavior matrix. A migration without that matrix risks dropping domain-specific status color rules, responsive sizing, action behavior or accessibility.

Next source audit should inspect the affected Accounting files individually, record every constructor argument and caller-owned behavior, then migrate only exact matches. Any finance-specific status presentation remains in Accounting; only neutral visual behavior belongs in alhambra_ui.

## Validation status

- Source/API inspection completed against main.
- Widget tests were added but have not yet been executed in GitHub Actions at PR creation.
- Do not treat this milestone as resolving the 44 historical missing UI edges. The scanner and a successful package analyze/test run remain required evidence.
- PR #785 is merged and corrects the changed-Dart formatter base fetch/newline handling; the follow-on Finance workflow was queued when this milestone began.

## Non-goals

- No new Finance dependency or plugin runtime.
- No duplicate Finance-local generic widget.
- No status taxonomy or financial policy in alhambra_ui.
- No broad legacy formatting or source rewrite.
