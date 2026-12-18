# F&B Kitchen SQLite persistence M6

## Decision

M6 adds an optional SQLite adapter as a separate package,
`modules/fnb/ky_kitchen_sqlite`. The `ky_kitchen` domain/UI package remains
storage-agnostic. This follows the established Alhambra pattern of keeping
persistence implementations outside capability/domain packages.

The existing POS outbox snapshot store is not reused: it is a host-injected
single-snapshot contract and does not provide an atomic multi-ticket write,
scoped idempotency claim and outbox append.

## Implementation

`SqliteKitchenDispatchStore` implements both M4 host ports:

- `KitchenOrderDispatchTransactionPort`
- `KitchenOrderDispatchOutboxPort`

It uses SQLite `BEGIN IMMEDIATE`, WAL for file-backed databases,
`synchronous=FULL`, foreign keys and a 5-second busy timeout. The schema
contains scoped dispatch claims, scoped ticket rows and a durable outbox.

## Guarantees

1. The unique claim key is (trusted scope, idempotency key).
2. Exact fingerprint replay returns original ticket/event IDs; changed
   fingerprint returns conflict.
3. Ticket writes, claim and outbox event are one transaction.
4. Revision planning occurs while the write transaction is held. Only queued
   older tickets are replaced automatically; in-progress, closed, legacy and
   ambiguous equal-revision cases require operator review.
5. Missing stations are not implicitly cancelled.
6. Outbox leases are claimed transactionally and completion is conditional on
   the current lease token.
7. Expired final-attempt leases are moved to dead letter after a worker crash.
8. Ticket serialization retains service context, dietary/allergen tags and
   source line/product/menu references.

## Reuse and ownership

- Kitchen owns preparation tickets and the dispatch contract.
- Commerce remains the accepted-order authority.
- The host owns authenticated scope, authorization, canonical fingerprint
  generation, station routing, database path/lifecycle, backup, encryption,
  worker scheduling, transport and audit of operator dead-letter replay.
- The SQLite package is optional; other hosts may implement the same ports with
  PostgreSQL, a cloud database or another durable store.
- No dependency on POS storage, payment, inventory or Finance persistence is
  introduced.

## Known boundaries

- SQLite is not encrypted by this adapter; host-level encryption/access
  controls are required where applicable.
- No distributed transaction with Commerce is claimed. Commerce must commit
  its accepted revision before kitchen acceptance is called.
- The adapter cannot authorize a scope string. Trusted scope must be injected
  by the authenticated host.
- Broker delivery remains at-least-once; consumers must deduplicate by event ID.
- A durable worker scheduler and broker publisher remain host responsibilities.
- Operator-review decisions are surfaced as
  `KitchenDispatchRevisionReviewRequired`; this package does not invent a
  user-facing resolution workflow.

## Validation

Focused tests were added for transaction atomicity outcomes, replay/conflict,
scope isolation, revision replacement, lease expiry, stale lease tokens,
dead-letter/requeue and file-backed restart. A dedicated `.github/workflows/fnb-kitchen-sqlite.yml` workflow now runs
formatting, analysis and tests for both `ky_kitchen` and
`ky_kitchen_sqlite` on relevant pushes and pull requests. No workflow result is
claimed as passed until GitHub Actions reports it.


## Durable ticket actions (M7)

- Keep ticket transitions behind `KitchenTicketTransitionPort`; never let a
  widget write SQLite directly or treat UI role flags as authorization.
- Require a unique command ID, authenticated operator context, expected stage
  and expected state version. Scope comes only from trusted host context.
- Apply `KitchenTicketActionPlan` as the canonical transition policy. Perform
  state-version compare-and-set and append the audit row in one transaction.
- Replayed command IDs must be idempotent. Stale commands must return the
  current ticket without changing state or creating an audit row.
- Preserve audit history as append-only; never clear or rewrite durable action
  records to implement UI history filters.
- When an accepted order revision replaces a queued ticket, increment its
  state version so commands issued against the previous revision become stale.
- Hosts authorize before calling the adapter and refresh/subscribe the board
  from scoped persisted reads. The in-memory controller is not a persistence
  boundary.
