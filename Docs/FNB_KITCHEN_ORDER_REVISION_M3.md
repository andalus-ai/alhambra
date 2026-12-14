# Kitchen order revision reconciliation (M3)

## Problem

M2 established a deterministic Commerce-to-Kitchen dispatch DTO and idempotency boundary. It did not define how an accepted order amendment interacts with tickets already persisted by a kitchen station. Reusing stable ticket IDs without a reconciliation policy could overwrite active preparation or implicitly reopen completed work.

## Implementation

The Kitchen package now exposes KitchenOrderRevisionPlan. It is a pure, immutable planner over an incoming dispatch batch and existing tickets for the same Commerce order.

| Existing ticket condition | M3 disposition |
| --- | --- |
| No matching ticket | Create |
| Same source revision | Replay candidate; host must compare canonical payload |
| Older revision, queued | Eligible for replacement |
| Older revision, firing/plating/ready | Operator review required |
| Older revision, served/cancelled | Closed; explicit reopen/amendment policy required |
| Missing source revision (legacy) | Operator review required |
| Existing ticket for a station absent from new batch | Leave untouched; never infer cancellation |

Older incoming revisions are rejected as stale. Duplicate persisted ticket IDs for the same order are rejected while planning. Tickets belonging to other orders are ignored by this order-scoped planner.

## Safety boundaries

- The planner does not mutate tickets, repositories or queues.
- A same-revision match is not proof of equal content. The host must compare canonical payloads and reject same-key/different-payload reuse.
- Only queued tickets with known source revisions are candidates for automatic replacement.
- Firing, plating and ready work must not be silently overwritten.
- Served/cancelled work must not be implicitly reopened.
- Removed stations or lines must not trigger implicit ticket/line cancellation.
- The host remains responsible for authenticated tenant/workspace scope, authorization, atomic persistence, outbox delivery, explicit amendment/cancellation commands and audit records.

## Validation

Added unit coverage for creation, queued replacement, stale revisions, equal-revision replay verification, in-progress review, closed-ticket protection, legacy tickets and removed-station behavior.

No Dart formatter, Flutter analyzer or Flutter test command was run in this GitHub-only workflow. CI/runtime validation remains required before merge.
