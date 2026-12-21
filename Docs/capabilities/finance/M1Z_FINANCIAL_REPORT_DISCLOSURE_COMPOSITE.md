# M1-Z Financial Report Disclosure Composite

## Scope

This milestone extracts the status and metadata row of a Financial Report Disclosure Review card into a Finance-owned composite. It uses the shared atomic `AHStatusPill`; it does not add report-specific concepts to `alhambra_ui`.

## Component layers

| Layer | Component | Responsibility |
|---|---|---|
| Atomic | `AHStatusPill` | Domain-neutral label rendering |
| Finance adapter | `FinancialReportDisclosureStatusBadge` | Preserves Finance badge API and styling while delegating rendering |
| Finance composite | `FinancialReportDisclosureReviewStatusGroup` | Composes status, priority, owner, note number and standards references |
| Finance card | `FinancialReportDisclosureReviewCard` | Owns disclosure card layout and user actions |

## Domain behavior retained

- Status labels come from `FinancialReportDisclosureResolutionStatus` and Finance's `_statusLabel` mapping.
- Approved, prepared, deferred, unresolved-required and unresolved-advisory colors/icons remain in the Finance widget layer.
- Required/advisory priority remains sourced from the disclosure requirement model.
- The group is presentation-only. It does not decide whether a period can close, authorize approval, persist resolutions or invoke workflow mutations.
- Existing Prepare, Approve, Defer and Clear callbacks remain on the parent card and screen. The composite does not absorb these actions.

## Validation added

`test/accounting/widgets/financial_report_disclosure_review_composite_test.dart` covers:

- Required unresolved disclosure → Needs review.
- Approved resolution → Approved.
- Unresolved advisory disclosure → Advisory, not Needs review.
- Priority, owner, note number and standards-reference metadata remain visible.

CI must run formatting, analyzer and widget tests before the milestone is considered validated.

## Scope boundary

This milestone intentionally implements the disclosure-review composite only. Release readiness, compliance, sign-off and approval presentation have separate models and workflow semantics; they should be audited and migrated in separate bounded steps rather than bundled into one generic report status component.
