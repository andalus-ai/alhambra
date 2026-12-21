# M1-Y Finance Checklist Composite

## Scope

This milestone establishes a real Finance-owned composite component over the shared atomic status primitive. It deliberately does not add a Finance-specific API to `alhambra_ui`.

## Component layers in this implementation

| Layer | Component | Responsibility |
|---|---|---|
| Atomic | `AHStatusPill` in `alhambra_ui` | Neutral compact label rendering, theme typography, border/fill, constraints and truncation |
| Finance adapter | `FinancialCloseStatusPill` | Preserves the existing Finance call-site API and supplies Finance's compact styling values |
| Finance composite | `FinancialCloseChecklistItemStatusGroup` | Maps a close checklist item into status, reference and optional amount labels |
| Finance composite | `FinancialCloseChecklistItemCard` | Combines title, description, status metadata and Finance-specific surface presentation |

## Behavior

- The checklist model remains the source of the status label and reference.
- The existing Finance mapping from `FinancialCloseItemStatus` to color and icon remains in Finance.
- Reference and amount colors remain Finance presentation decisions.
- Amount metadata is omitted when `amountLabel` is null.
- The status group owns only presentation composition. It does not perform checklist state transitions, authorize close operations, or mutate the checklist model.
- `FinancialCloseStatusPill` remains as a compatibility adapter for existing Finance call sites while delegating neutral rendering to `AHStatusPill`.

## Tests added

`test/accounting/widgets/financial_close_checklist_composite_test.dart` covers:

- Domain status, reference and amount are displayed together.
- Optional amount metadata is omitted when absent.
- Blocked status remains visible in the dark presentation.
- Widget construction completes without rendering exceptions.

## Migration decision

This is a one-capability composite, so it remains in `ky_accounting`. It is not promoted into shared UI. A future shared composite should require evidence that at least two independent capabilities need the same domain-neutral pattern.

## Validation status

Source changes and focused widget tests are committed to the PR branch. GitHub Actions must still run formatting, analysis and widget tests before this milestone can be considered validated. No test pass is claimed at PR creation.

## Next candidates

- Finance report release/review status presentation, after auditing its status model and existing call sites.
- A neutral report-status composite only if another capability needs the same report-neutral data contract and presentation structure.
