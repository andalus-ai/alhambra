# F&B Unified Design-System Extraction — M13 Loading, Empty, Error and Feedback States

## Audit scope

Reviewed the canonical `packages/alhambra_ui` state and feedback primitives, the package public barrel and guidance, and representative state/feedback consumers in Commerce Inventory, Commerce Order, Billing, Kitchen and Restaurant.

## Existing shared foundation

The shared package already exports distinct presentation and classification owners:

- `LoadingState`: centered indeterminate progress with an optional message.
- `EmptyState`: centered icon/title/message and caller-provided action.
- `ErrorState`: centered error icon/title/message and optional caller-provided retry action.
- `UnauthorizedState`: access-denied presentation with optional caller-provided action.
- `UiError` / `UiErrorClass`: presentation-level error classification and generic headline/guidance/retryability.
- `AHInlineNotice`: compact inline notice surface with caller-owned content, colors, trailing actions and optional live-region/label semantics.
- `AlhambraFeedback`: snackbar helpers for success, error and informational messages.
- `LabeledProgress`: labeled determinate/indeterminate linear progress.

These are different presentation contexts, not one universal state widget. Keep full-page/region states separate from inline notices, transient snackbars and progress embedded in a task.

## Observed capability patterns

### Commerce Inventory

- Several empty-state widgets encode the distinction between a genuinely empty source and a filtered result set, and provide reset-filter or create actions.
- Stock, branch, warehouse and worksheet empty states have different operational copy and actions.
- These are valid capability compositions. Their domain-specific copy, source-row/filtered-state decision and reset action must remain Inventory-owned.
- Inventory imports a separate `AppEmptyState` utility from the shared modules tree; its source was not available at the audited path in the current repository tree. Do not infer its implementation or replace it based on the import alone.

### Commerce Order

- Saved-workspace empty states are compact, contextual hints about creating or finding shortcuts, not full-page no-data states.
- Their copy and workspace semantics remain Order-owned. They should not be forced into a centered `EmptyState` layout merely because their names contain “empty”.

### Finance Billing

- `BillingEmptyState` and `BillingInvoiceEmptyState` locally construct bordered, icon-led empty surfaces with hard-coded light palette values and typography.
- These are the clearest candidates for a later consumer migration to shared neutral presentation, provided the existing shared `EmptyState` or a caller-configurable shared composition can preserve their bounded layout, alignment, padding, optional title/icon/action and responsive behavior.
- Billing owns invoice semantics, messages, filtering and recovery actions. Shared UI should own only reusable visual treatment.

### Kitchen

- `KitchenTicketActionFeedbackBanner` already delegates layout, colors, copy and live-region semantics to `AHInlineNotice`.
- Ticket outcome-to-icon/color mapping, undo and dismiss actions correctly remain Kitchen-owned.
- Do not add a second shared “action feedback banner” or ticket-aware feedback component.

### Restaurant

- `RestaurantReservationQrActionFeedbackNotice` already uses `AHInlineNotice`; Restaurant retains its presenter, status-to-tone mapping, semantics and dismiss action.
- `RestaurantEmptyState` is actually a compact inline no-results notice with an optional reset action. It is not equivalent to the centered, title-led shared `EmptyState`.
- Reservation QR guidance, expiry, selected-action and refresh notices are distinct operator workflows. Keep their presenters, wording and action policies in Restaurant.

## M13 decision

No new universal `AHEmptyState`, `AHErrorState`, `AHLoadingState`, feedback bus, toast manager or state controller is added.

The existing `EmptyState`, `ErrorState`, `LoadingState` and `UnauthorizedState` already provide neutral shared foundations. Renaming them with an `AH` prefix now would add source churn without evidence that the names are the blocking problem. Keep their existing public exports stable until a dedicated compatibility/migration milestone has traced downstream consumers.

`AHInlineNotice` is already the shared inline visual primitive. Capability wrappers should continue to supply domain meaning and actions rather than create parallel visual containers.

## Shared vs capability ownership

Shared UI owns:

- Theme-aware visual layout, spacing, typography and semantic color defaults.
- Neutral icon/title/message/action slots.
- Accessible semantics, live-region behavior, focus and touch-target defaults.
- Generic progress indicator presentation.
- Generic error classification only where it remains presentation-level and never exposes backend internals.

Capabilities own:

- Whether a state is empty, filtered-empty, unauthorized, stale, partially available or actionable.
- Domain-specific copy, localization keys and recovery guidance.
- Retry/reset/create/undo/dismiss actions and permission checks.
- Error translation from service/domain failures to safe user-facing presentation.
- Workflow-specific inline notices and contextual empty hints.
- Whether a state replaces a page, occupies a panel, appears inline or is transient.

Never render raw exception details or internal error payloads to users. Keep authorization authoritative in the backend; UI state is presentation only.

## Recommended next implementation gate

Billing is the strongest candidate for a small, evidence-based migration because its two empty-state widgets locally duplicate visual treatment. Before implementing:

1. Inspect all Billing call sites and snapshot/widget tests for expected dimensions, alignment, padding, icon/title variants and action behavior.
2. Compare those requirements with the existing shared `EmptyState`; do not assume it is a drop-in replacement because it is centered and uses a fixed 56px icon.
3. If the shared API cannot preserve Billing's compact bounded layout without adding domain-specific knobs, introduce only a neutral composite after confirming a second independent capability needs the same contract.
4. Migrate Billing behind its existing widget names as compatibility facades if the behavior is preserved.
5. Add focused tests for light/dark themes, narrow widths, long localized copy, text scaling, semantics and optional actions.

## Validation

Documentation-only architecture audit. No source code or tests changed. Existing shared source files, public exports, package guidance and representative capability widgets were inspected on current `main`. No local Flutter test or analyzer run is claimed.
