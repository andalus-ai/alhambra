# F&B Kitchen durable action reconciliation lifecycle M30

## Goal

Separate the lifetime of a durable command from the lifetime of its local read-reconciliation work. A completed network call must not imply that the operator's board is synchronized.

## Lifecycle

| State | Meaning | Same-ticket action |
| --- | --- | --- |
| submitting | Durable transition request is in flight | Suppressed |
| reconciling | A typed durable response arrived; authoritative board refresh is in progress | Suppressed |
| reconciliationRequired | The write outcome or follow-up read needs an explicit fresh authoritative read | Not blocked by the completed request; operator can inspect and refresh |

The existing `isActionInProgress(ticketId)` and aggregate `actionInProgress` remain network-operation compatibility signals. The new `actionLifecycleFor(ticketId)` and `ticketsRequiringReconciliation` expose the distinct local recovery state.

## Concurrency rules

- Lifecycle state is keyed by immutable ticket ID. Different tickets remain independent.
- A successful authoritative refresh clears only reconciliation-required operations associated with the station that was actually queried.
- A refresh for another selected station cannot clear pending work for the original station.
- A refresh cannot clear an operation that is still submitting or reconciling.
- An unsuccessful, superseded or station-obsolete refresh leaves the pending reconciliation marker intact.
- A thrown transition exception is uncertain; keep a reconciliation-required marker until a later successful authoritative read.
- A typed outcome followed by a failed refresh is retained as pending local reconciliation. For an accepted write, feedback continues to distinguish accepted persistence from a failed read.

## Ownership and boundaries

- Kitchen owns only client-side operation tracking and the recovery hint.
- The durable adapter owns persistence, idempotency, authorization and optimistic concurrency.
- The query port owns authoritative state retrieval.
- No automatic command replay, local optimistic mutation, retry worker, event bus or second lifecycle engine is introduced.
- Existing AH* design-system primitives and the current board feedback surface remain the presentation foundation; no generic UI atom is added.

## Validation

Coordinator regression coverage verifies that an accepted write with a failed reconciliation read leaves a pending lifecycle after the network action lock ends, and that a later successful read for the same station clears the marker. Existing tests continue to cover stale/duplicate outcomes, transport uncertainty, per-ticket concurrency and stale read-generation fencing.

Flutter/Dart SDK was unavailable in the implementation environment, so local formatting, analysis and tests were not run. GitHub Actions is the CI gate.
