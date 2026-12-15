# ky_kitchen_sqlite

SQLite persistence adapter for the reusable Alhambra Kitchen dispatch
contracts. It is intentionally separate from `ky_kitchen`: the kitchen domain
package remains storage-agnostic, while hosts may opt into this adapter or
supply another implementation.

## Contracts implemented

`SqliteKitchenDispatchStore` implements:

- `KitchenOrderDispatchTransactionPort` — atomically claims the scoped
  idempotency key, persists all station tickets and appends one outbox event.
- `KitchenOrderDispatchOutboxPort` — atomically leases pending events,
  conditionally acknowledges/reschedules by lease token, and supports an
  explicit dead-letter requeue operation.
- `KitchenTicketTransitionPort` — applies authorized stage commands with
  optimistic state-version checks and writes operator audit rows atomically.

- `listTickets` reads tickets only within the supplied trusted scope, with an
  optional order filter. The host must authorize the scope before calling it.

## Transaction and revision guarantees

- Uses SQLite `BEGIN IMMEDIATE` for commit, claim, acknowledgement and retry
  transitions. Unique keys and the database write lock coordinate independent
  connections/processes sharing the same file.
- Exact same-scope/key/fingerprint replay returns the original ticket/event
  IDs. Same key with a different fingerprint returns an idempotency conflict.
- Ticket rows, dispatch claim and outbox row commit or roll back together.
- A new revision replaces only older queued station tickets. Equal revisions
  without a matching claim, in-progress tickets, closed tickets and legacy
  tickets raise `KitchenDispatchRevisionReviewRequired`; callers must route
  that to an authorized operator review flow.
- Stations absent from a newer revision are left untouched; no implicit
  cancellation is inferred.
- Ticket JSON preserves line/product/menu identities, modifiers,
  dietary/allergen tags, notes and service context/alerts.
- Outbox delivery is at-least-once. Expired leases may be reclaimed, stale
  lease tokens cannot acknowledge or reschedule a newer lease, and a crashed
  final attempt is terminalized to dead letter after lease expiry.

## Host bootstrap

The host chooses and opens the database path, applies its filesystem access
controls, backup/restore policy and encryption-at-rest strategy, then injects
the store into the kitchen acceptance service and dispatcher:

```dart
final store = SqliteKitchenDispatchStore(databasePath);
final acceptance = KitchenOrderDispatchAcceptanceService(
  transactions: store,
);
final dispatcher = KitchenOrderDispatchOutboxDispatcher(
  store: store,
  publisher: hostPublisher,
  workerId: hostWorkerId,
);
```

Resolve trusted tenant/workspace scope from authenticated server/host context.
Compute a versioned canonical fingerprint over every dispatch-relevant
snapshot field. Invoke acceptance only after Commerce has committed the
accepted order revision. The package does not authenticate, authorize, route
stations, schedule workers or provide a broker.

The adapter also persists ticket stage transitions and immutable operator
history. The host must authorize each command, resolve the operator identity,
and provide a unique command ID plus the ticket's expected stage and state
version. Replayed command IDs with the same command payload are idempotent; reusing an
ID with a different payload returns `idempotencyConflict`. Stale versions
return `staleState` with the current ticket and never overwrite a newer action. The
adapter reuses `KitchenTicketActionPlan` for legal transitions. The in-memory
`KitchenBoardController` remains a presentation/controller utility; production
hosts should call this port from their authorized command service and refresh
the board from scoped persisted reads.

## Security and operational limits

- SQLite is not encrypted by this adapter. The host must select an appropriate
  encrypted storage strategy where required and protect database, WAL and SHM
  files, backups and logs.
- One store instance owns one SQLite connection. Multiple store instances may
  coordinate through SQLite locks; do not concurrently use one instance from
  arbitrary isolates.
- Configure the file path and lifecycle in the host; do not put tenant IDs in
  filenames as a substitute for row-level scope enforcement.
- The adapter trusts the caller's scope and fingerprint. It is not an
  authorization boundary.
- Dead-letter replay is an operator action. The host must authorize and audit
  it before calling `requeueDeadLetter`.
- No distributed transaction with Commerce is claimed. Commerce acceptance
  must commit first; this adapter atomically records the downstream kitchen
  work and its notification.

## Validation

Tests cover idempotent replay/conflict, scope isolation, queued revision
replacement, lease reclaim, stale-token rejection, retry/dead-letter behavior
and file-backed restart persistence. Run:

```sh
flutter pub get
dart format lib test
dart analyze
dart test
```

The adapter implements `KitchenTicketQueryPort` and supports optional order and station filters on scope-filtered ticket reads. Every query requires a host-resolved trusted scope; this adapter does not authorize that scope.


## Durable ticket event journal and replay (M13)

The adapter also implements `KitchenTicketSyncReplayPort`. Ticket-created
snapshots and successful operator-transition snapshots are appended to the
scope's event journal inside the same `BEGIN IMMEDIATE` transaction as the
ticket mutation. Exact dispatch idempotency replays do not append duplicate
events. Each scope has an independent monotonically increasing cursor.

Use `currentCursor` to obtain the high-water mark and `replayAfter` for
bounded pages (maximum 500). A cursor from another scope or ahead of the
high-water mark is rejected. If retention has removed events after a cursor,
the page returns `cursorExpired: true` with no partial events; the host must
load a fresh authorized ticket snapshot before resuming.

Retention is explicit and host-operated through
`pruneSyncEventsBefore`. The supplied position is the first position to keep;
older cursors become expired. Do not prune more aggressively than the retention
window advertised to clients. The journal stores complete ticket snapshots,
not only event deltas, so consumers can reconcile state versions.

The journal is durable within this SQLite database and is not a transport. The
host still owns authenticated scope, authorization, snapshot/replay orchestration,
retention scheduling and WebSocket/SSE publication.


## Atomic ticket snapshot and cursor (M15)

`SqliteKitchenDispatchStore.loadSnapshot` implements
`KitchenTicketSyncSnapshotPort`. It reads scope-filtered ticket rows and the
journal high-water cursor within one `BEGIN IMMEDIATE` transaction, so a
concurrent ticket mutation cannot fall between the snapshot and cursor reads.
The cursor remains scope-wide when ticket rows are station-filtered. The host
must authorize the trusted scope before calling this adapter.
