# M2-A — Financial Report Presentation Composition

## Decision

The report pack view now composes report-pack compliance and release governance through a Finance-owned presentation component. The composition is additive and does not introduce a shared or synthetic `ReportStatus`.

## Separate meanings

- **Report-pack readiness** remains derived from `FinancialReportPack.complianceItems` and is rendered by the existing pack header and SAK / IFRS compliance panel.
- **Release governance** remains supplied by `FinancialReportReleaseControlSummary`, including package integrity, management measures, sign-off and distribution stages.
- **Disclosure review** remains a separate workflow with its own requirements, resolution state and Finance-owned status mapping (M1-Z).
- Period-close state and ledger controls remain owned by their existing close/accounting models.

A report can have complete compliance checks and still be blocked from release because sign-off or distribution is incomplete. Conversely, a release-control summary must not rewrite or imply the compliance result.

## Implementation

- Added `FinancialReportGovernanceSummary` as a presentation-only composition of the existing compliance and release-control panels.
- Added optional `releaseControlSummary` input to `FinancialReportPackView`. Existing callers remain source-compatible and omit release governance by default.
- Kept all readiness calculations, stage statuses, release-complete decisions and callbacks in their existing Finance models/application workflows.
- Preserved responsive behavior by reusing the existing panels and their layout constraints; no new dependency or shared UI primitive was introduced.

## Validation

- Added widget coverage for displaying both independent summaries and for the backward-compatible no-release-summary path.
- Flutter formatter, analyzer and widget-test outcomes are determined by the PR's Flutter 3.50.1 workflow; no local or CI pass is claimed in this document.

## Next gate

Trace the report-pack composition call sites and supply release summaries only from the existing release-control application workflow. Do not synthesize release state from compliance ratios or infer sign-off/distribution state from navigation or UI presence.


## M2-B — Release governance integration coverage

The release-control service now has focused regression coverage for the independent release gates:

- A complete distribution cannot compensate for a missing required sign-off.
- A sent item that requires acknowledgement remains incomplete, independently of sign-off.
- Changed package integrity blocks release and prevents distribution.
- Release completion requires package integrity, required sign-offs and distribution to be complete.
- An explicitly advisory/non-required sign-off does not block release.

The report-pack widget test continues to prove that compliance and release governance are presented as separate summaries, including the compatibility path when no release summary is supplied.

These are deterministic service/widget tests. They do not claim persistence durability, tenant authorization, or provider hydration behavior. Provider-level mutation/invalidation coverage remains a separate gate because the current release repositories are host-injected through Finance snapshot storage.
## Host composition wiring

The canonical report-pack route in `FinancialStatementsScreen` supplies `currentFinancialReportReleaseControlSummaryProvider` to `FinancialReportPackView.releaseControlSummary`. That provider composes the existing sign-off, distribution, package-integrity and management-measure release inputs through `FinancialReportReleaseControlService`. The view remains a consumer of a completed summary; it does not calculate release readiness itself.

The separate Report Release center continues to use the same provider and retains its dedicated operational controls. This avoids a second release-summary calculation path and keeps mutations in the release workflows.


## M2-C — Riverpod release-summary invalidation

The provider-level regression test composes the real release-sign-off and release-distribution StateNotifier providers with in-memory repository implementations, while overriding the host snapshot repositories and unrelated report inputs. It verifies:

- A sign-off write updates the sign-off stage of the canonical release summary.
- A distribution acknowledgement updates distribution readiness and completes the release only after all other gates are satisfied.
- Removing the distribution resolution invalidates the same summary and returns release readiness to incomplete.
- Sign-off and distribution remain independent inputs throughout the sequence.

This test proves in-process Riverpod dependency invalidation against the in-memory repository contract. It does not prove snapshot durability, tenant authorization, encryption, hydration recovery, or persistence transaction semantics. The report-pack route and Report Release center both consume the canonical currentFinancialReportReleaseControlSummaryProvider; the test protects that shared provider's state composition, not screen navigation/rendering.
