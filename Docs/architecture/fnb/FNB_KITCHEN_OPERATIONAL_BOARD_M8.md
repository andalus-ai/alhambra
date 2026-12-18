# F&B Kitchen operational board M8

## Goal

Connect the existing responsive Kitchen Board presentation to the durable
ticket query and transition contracts introduced in M6–M7.

## Implementation

- `KitchenBoardOperationalScreen` composes the existing `KitchenBoardScreen`
  rather than copying or replacing its responsive station/ticket layouts.
- On entry and station-scope changes it loads tickets through
  `KitchenBoardAsyncCoordinator` and `KitchenTicketQueryPort`.
- Operator actions are routed through the coordinator and durable
  `KitchenTicketTransitionPort`; the production surface does not call the
  legacy in-memory ticket mutation methods.
- Loading, refreshing, action-in-progress and synchronization-error states are
  surfaced while the existing board remains visible during refresh.
- A selected-ticket activity panel reads append-only operator audit rows from
  durable storage.
- Coordinator history reads are request-versioned and discard late responses
  after a newer read or ticket selection. Read failures are exposed separately
  from board-ticket query failures.

## Reuse and ownership

- `KitchenBoardScreen` and `KitchenBoardController` remain the canonical
  reusable presentation and selection layer.
- `KitchenBoardAsyncCoordinator` orchestrates existing query/transition
  ports; no new persistence abstraction or UI state framework is introduced.
- `KitchenTicketActionAuditRecord` is the durable history source. The
  bounded in-memory `KitchenTicketActionHistory` remains a local feedback
  convenience and is not presented as authoritative history.
- The host supplies authenticated trusted scope, authorization-aware ports,
  operator identity and command factory. The screen is not a security boundary.

## Compatibility

`KitchenBoardScreen` remains usable directly for previews, demos and
in-memory tests. Hosts opt into `KitchenBoardOperationalScreen` when they
have wired the durable query and transition ports.

## Validation

Coordinator tests cover persisted history reads and late-response rejection
when the selected ticket changes. Existing tests cover station-scoped ticket
refresh, stale response handling and durable transition reconciliation.
GitHub Actions is the validation authority; no test pass is claimed until the
workflow completes.
