# ky_kitchen

Reusable kitchen management models for Kaysir FnB operations. The package
focuses on ticket queues, station load, shared FnB pressure states, and
dashboard-ready station board data that can be consumed by kitchen and
restaurant modules.

## Public API

- `KitchenBoardController` coordinates board state, station filters, station
  selection, ticket selection, and visible ticket lists.
- `KitchenBoardScreen` composes the controller with reusable station and ticket
  widgets into a responsive operator surface.
- `KitchenTicket` and `KitchenTicketQueue` model ticket timing, stages, and
  priority ordering.
- `KitchenTicketActionPlan` centralizes legal ticket workflow transitions for
  screens, services, and tests.
- `KitchenTicketActionResult` describes applied, missing, and unavailable action
  outcomes for feedback surfaces and integration logs.
- `KitchenTicketActionFeedbackBanner` renders action outcome feedback with
  optional local undo and dismiss affordances.
- `KitchenTicketActionHistory` and `KitchenTicketActionHistoryList` provide a
  bounded, newest-first operator activity trail.
- `FnbAttentionSignal` and `FnbAttentionSignalQueue` are re-exported for
  kitchen boards that need to contribute to cross-FnB attention feeds.
- `KitchenOperatorContext` identifies the current staff/operator for auditable
  handoff verification records.
- `KitchenHandoffAuditEntry` and `KitchenHandoffAuditList` retain recently
  served handoff verification summaries after active checklist state is pruned.
- `KitchenStationLoad` derives per-station pressure from open tickets.
- `KitchenStationBoard` turns station metadata plus a queue into summaries,
  filters, priority queues, and dashboard-ready totals.
- `KitchenServiceAlertSummary` adapts active tickets into the shared
  `FnbServiceAlertSummary` rollup for consistent alert triage across FnB
  surfaces, including shared lifecycle counts for actionable, snoozed, and
  resolved alerts.
- `KitchenStationPressureCallout` presents the shared top-station pressure
  signal as a focused operator shortcut.
- `KitchenTicketCard` and `KitchenTicketQueueList` provide reusable production
  queue surfaces for station dashboards and operator screens.
- Shared station, pressure, menu, and recipe models are re-exported from
  `ky_fnb_core`.
- `KitchenRecipeProductionEntry` is a kitchen-facing alias for the shared
  `FnbRecipeProductionEntry` core model.
- `KitchenRecipeProductionSummary` is a kitchen-facing alias for the shared
  `FnbRecipeProductionSummary` core model.
- `KitchenRecipeProductionSummary`, `KitchenRecipeProductionPanel`, and
  `KitchenRecipeProductionTile` turn shared menu and recipe data into a compact
  kitchen production review surface.
- `KitchenBoardController` and `KitchenBoardScreen` can consume shared recipe
  and menu catalogs to show station-scoped production review inside the kitchen
  board.

## Commerce order dispatch

`KitchenOrderDispatchBatch.fromAcceptedOrder` maps a host-adapted accepted Commerce order snapshot into one preparation ticket per routed station. The contract preserves the source order ID/revision, source line ID, product ID, menu item ID, quantity, modifiers, dietary/allergen tags and kitchen notes. The host supplies station routing and trusted tenant/workspace scope; those are not inferred or accepted from plugin UI.

`KitchenOrderDispatchPort` is a host-owned persistence boundary. Implementations must atomically deduplicate retries by the batch idempotency key, return the original ticket IDs for duplicate deliveries, and reject reuse of a key with a different payload. This package defines the contract and deterministic mapping only; it does not claim a concrete Commerce backend adapter or durable outbox is installed.

## Host-owned transactional dispatch and outbox

`KitchenOrderDispatchTransactionPort` defines the atomic host write boundary:
a trusted scope + idempotency claim, all station tickets, and one outbox event
must commit in the same database transaction. The host computes a canonical
payload fingerprint; a reused scope/key with a different fingerprint is a
conflict, while an exact replay returns the original ticket and event IDs.

`KitchenOrderDispatchOutboxPort` defines atomic worker claims, lease-token
conditional acknowledgement and retry scheduling. `KitchenOrderDispatchOutboxDispatcher`
provides at-least-once delivery with bounded attempts and backoff. Publishers
must deduplicate by event ID.

`KitchenOrderDispatchAcceptanceService` is the host composition coordinator
for an already-accepted Commerce order. The host supplies authenticated scope,
a canonical fingerprint over every dispatch-relevant field, and the accepted
order snapshot. The service maps the snapshot and delegates the atomic commit;
it does not authorize the caller, calculate the fingerprint, persist data,
schedule workers or publish messages.

These are contracts and a transport-neutral coordinator/dispatcher, not a
production database adapter. The host must supply durable transactional
storage, trusted authentication scope, worker scheduling and a publisher.
An in-memory or single-isolate fake is suitable only for tests.
## Order revision reconciliation

KitchenOrderRevisionPlan.create compares an incoming dispatch batch with persisted tickets for the same Commerce order. It classifies each station ticket as create, same-revision replay candidate, queued replacement, stale revision rejection, or operator-review-required (in-progress, closed or legacy ticket). It never mutates storage.

Only queued tickets with a known older source revision are eligible for automatic replacement. Firing, plating and ready tickets require explicit operator review; served/cancelled tickets are never implicitly reopened. Tickets for stations absent from the incoming batch are returned as untouched, not cancelled. Equal revisions are replay candidates only: the host must still compare canonical payloads and reject same-key/different-payload reuse.

The host applies a fully validated plan transactionally under trusted tenant and workspace scope. This planner is a safety policy, not a durable repository, outbox, authorization implementation or substitute for explicit amendment and cancellation commands.

## Optional durable adapter

The separate `ky_kitchen_sqlite` package implements the dispatch transaction
and outbox contracts with SQLite. It is not a dependency of this package.
Hosts choose the storage engine and inject its implementation; see
[`ky_kitchen_sqlite`](../ky_kitchen_sqlite/README.md) and
[`F&B Kitchen SQLite persistence M6`](../../../Docs/FNB_KITCHEN_SQLITE_PERSISTENCE_M6.md).

## Legacy order compatibility

`models/order.dart` is retained as a legacy, sale-shaped compatibility API. It exposes customer and monetary fields and must not become the source of truth for sales or payments. New kitchen preparation workflows should use `KitchenTicket` and its explicit action model, correlated to an accepted Commerce order through a host-owned adapter. Do not remove or change the old model/export until consumers and persisted formats have been traced and a compatibility migration is tested.

## Migration note

Older prototype screens remain in `lib/` while the package is being migrated to
the modular API. They are intentionally excluded from analysis until they are
rebuilt as small screens, widgets, controllers, and providers on top of the
clean model layer.

## Example

```dart
final board = KitchenStationBoard.fromQueue(
  stations: stations,
  queue: KitchenTicketQueue(tickets: tickets, now: DateTime.now()),
);

final topStation = board.priorityQueue.topStation;
final pressureLoads = board.filteredLoads(FnbKitchenStationFilter.pressure);

const operator = KitchenOperatorContext(
  id: 'expo-lead',
  displayName: 'Dimas',
  roleLabel: 'Expo lead',
);

final controller = KitchenBoardController(stations: stations, queue: queue);
controller.selectFilter(FnbKitchenStationFilter.pressure);
final result = controller.applySelectedTicketActionResult(
  KitchenTicketAction.startFiring,
);
controller.undoLastTicketAction();
final recentActivity = controller.actionHistory.results;
final production = controller.scopedRecipeProductionSummary;

KitchenBoardScreen(controller: controller, operatorContext: operator);
KitchenTicketAction.startFiring.applyTo(ticket);
KitchenTicketQueueList(queue: queue, onTicketSelected: openTicket);
```

## Scoped ticket queries (M8)

`KitchenTicketQueryPort` is the storage-agnostic read boundary for durable kitchen boards. It supports optional order and station filters while always requiring a trusted host-resolved scope. `SqliteKitchenDispatchStore` implements this port and applies all supplied filters in one parameterized query. Existing `listTickets(trustedScopeId, orderId)` callers remain source-compatible; station filtering is additive.

The port is a persistence query, not an authorization system or live subscription. Hosts must authorize the scope, refresh or subscribe using their own lifecycle, and provide the resulting tickets to `KitchenBoardController.updateData`. Do not make the core package depend on SQLite, Riverpod, a router or a realtime transport.

## Async durable board integration (M9)

`KitchenBoardAsyncCoordinator` composes the existing synchronous `KitchenBoardController` with host-provided `KitchenTicketQueryPort` and `KitchenTicketTransitionPort` implementations. It exposes load/action lifecycle state, performs station-scoped refreshes, discards obsolete responses and refreshes persisted tickets after durable action outcomes. The host supplies trusted scope, a fresh idempotency key and authenticated operator context through the command factory. The coordinator preserves the existing local handoff-verification action guard before dispatch. The coordinator does not own authorization, persistence, polling, realtime subscriptions or durable history presentation. Existing in-memory controller consumers remain unchanged.


## Optional realtime board synchronization (M10)

`KitchenTicketSyncPort` is the host-injected subscription contract; it has no WebSocket, SSE, broker or polling dependency. `KitchenBoardSyncCoordinator` loads a durable snapshot before subscribing, rejects foreign-scope and duplicate events, applies only monotonic per-ticket state versions, and refreshes durable state when it detects a version gap or stream interruption. The host owns authentication, authorization, transport, durable cursors, reconnect/backoff and adapter lifecycle. Hosts without realtime can continue using `KitchenBoardAsyncCoordinator.refresh()` or their own polling lifecycle. See [M10 architecture](../../../Docs/FNB_KITCHEN_REALTIME_SYNC_M10.md).


## Durable operational board (M8)

`KitchenBoardOperationalScreen` composes the existing responsive `KitchenBoardScreen` with `KitchenBoardAsyncCoordinator`. It loads scope-filtered persisted tickets on entry and station changes, routes ticket actions through `KitchenTicketTransitionPort`, exposes loading/refresh/error feedback, and presents persisted operator audit records for the selected ticket. The coordinator discards stale ticket/history reads when a newer request or selection supersedes them.

The host must provide authenticated trusted scope, authorization-aware query/transition adapters and a command factory that binds command IDs and operator context to the authenticated principal. The widget is an optional integration surface; the original `KitchenBoardScreen` and in-memory controller remain available for previews, demos and tests. The operational widget does not make UI visibility an authorization boundary.


## Race-free realtime handoff (M11)

`KitchenBoardSyncCoordinator` now subscribes before reading the durable
snapshot, buffers events during that read, and replays them after applying the
snapshot. This closes the lost-event window between snapshot completion and
subscription. The pre-snapshot buffer is bounded; overflow triggers a fresh
durable read rather than partial replay. Snapshot reconciliation also preserves
a locally observed ticket version newer than a slow snapshot response.

The coordinator subscribes at trusted scope and applies station visibility
locally. Stream completion is surfaced as reconnecting; the host remains
responsible for reconnect scheduling, durable cursors, transport, auth and
authorization. See [M11](../../../Docs/FNB_KITCHEN_REALTIME_HANDOFF_M11.md).


## Durable realtime replay contract (M12)

`KitchenTicketSyncReplayPort` defines a host-injected durable replay seam
alongside the existing live `KitchenTicketSyncPort`. Cursors are bound to a
trusted scope and monotonically increasing position. Replay pages carry
strictly ordered, explicitly sequenced committed ticket snapshots. The page
model rejects cross-scope, unsequenced, non-monotonic and partial-expiry
responses.

The optional `cursorPosition` on `KitchenTicketSyncEvent` distinguishes
durable journal events from ephemeral notifications. A transport without a
durable sequence may still feed the live board, but cannot advertise
gap-free resume. An expired cursor must trigger an authorized fresh snapshot;
adapters must never silently jump to the latest event.

M12 defines the domain contract and invariants only. It does not yet provide a
SQLite event journal, transport adapter, cursor retention policy or host replay
orchestration. Those are the next implementation boundary; see
[Durable sync cursors M12](../../../Docs/FNB_KITCHEN_DURABLE_SYNC_CURSORS_M12.md).


## Durable sync checkpoint recovery (M14)

`KitchenTicketSyncRecoveryRunner` replays the M13 journal from a host-owned
checkpoint. It applies events sequentially and advances the checkpoint only
after each successful application through compare-and-set. A crash between
application and checkpoint persistence can redeliver an event, so handlers
must be idempotent. Replay is bounded by page size (1–500) and page budget.

The runner reports completion, page-budget exhaustion, cursor expiry and
checkpoint conflict. Expired cursors never auto-reset: the host must apply a
fresh authorized snapshot, then replace the checkpoint with the cursor
consistent with that snapshot. The host owns durable checkpoint storage,
authorization, live subscription and buffering, snapshot consistency and
transport. Cursors are not authorization tokens.


## Host lifecycle integration (M17)

Kitchen sync is composed by the application host, not by the board widget.
The host authorizes the active tenant/workspace, derives a trusted scope,
injects scope-bound transport/replay/snapshot/checkpoint adapters, and starts
one `KitchenTicketSyncSession` for that scope. Reuse Alhambra's plugin and
runtime-scope lifecycle contracts for activation and disposal; runtime IDs
are not authorization credentials. The host must serialize snapshot
checkpoint replacement per scope, own reconnect scheduling, and stop/await
sessions on deactivation or authorization revocation.

The integration audit, startup/shutdown sequence, security invariants and
acceptance test matrix are documented in
[M17 host integration](../../../Docs/FNB_KITCHEN_SYNC_HOST_INTEGRATION_M17.md).


## SSE wake-up adapter (M18)

The optional `ky_kitchen_network` package adapts Alhambra's generic
`SseClient` into `KitchenTicketSyncWakeupPort`. SSE frames are intentionally
treated only as wake-up signals: payloads are not trusted as ticket state and
do not advance a cursor. The session always reconciles from the scoped durable
journal.

The adapter is bound at construction to a host-authorized HTTPS endpoint,
trusted scope and host-supplied headers. It rejects scope mismatch and
credential-bearing URLs. Cancellation of the returned stream cancels the
underlying SSE subscription.

The current `alhambra_network` SSE API is an interface, not a concrete
HTTP/SSE implementation. The host must inject its configured implementation,
provide fresh authorization headers, and own reconnect/backoff and
connectivity lifecycle. Do not interpret this adapter as a complete production
SSE client. See [M18](../../../Docs/FNB_KITCHEN_SSE_WAKEUP_M18.md).


## Shared design-system primitives (M7)

Kitchen widgets use the canonical `AHStatusBadge`, `AHStatusPill` and
`AHMetricChip` APIs from `alhambra_ui` for neutral presentation. Kitchen
continues to own service-status mapping, ticket timing, station pressure,
recipe-production semantics and workflow composites. The deprecated
`FnbStatusBadge`, `FnbStatusPill` and `FnbMetricChip` adapters remain
available through `ky_fnb_core` for downstream compatibility; do not add
new consumers. See [M7 Kitchen primitive alignment](../../../Docs/architecture/fnb/FNB_KITCHEN_AH_PRIMITIVE_ALIGNMENT_M7.md).
