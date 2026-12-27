# Kitchen operator feedback and selection announcements M25

Status: **implemented; CI verification pending**

## Decision

The Kitchen board has three ways to select tickets outside the primary queue: dispatch, pacing and service alerts. All route through `KitchenBoardController.selectTicket`. The controller now exposes a concise announcement only when that explicit command changes the selected ticket. `KitchenBoardScreen` presents that value through one live-region semantics node.

The announcement identifies the selected ticket using its customer/service label, station and order reference. It does not move keyboard focus or alter ticket selection semantics.

## Feedback ownership

- Ticket action outcomes remain owned by `KitchenTicketActionFeedbackBanner`, which uses the shared `AHInlineNotice` live region.
- Explicit ticket-selection feedback is owned once by `KitchenBoardScreen`, not independently by each selectable child panel.
- Ticket cards continue to expose their selected state through their existing semantics.
- No new global design-system primitive or domain event bus is introduced.

## Noise prevention

- Selecting the already-selected ticket is a no-op and does not emit a new announcement.
- Queue refreshes, clock updates, priority reordering and automatic selection normalization do not modify the announcement.
- Clearing explicit ticket selection clears the announcement.
- Selection feedback does not change focus. Existing stable ticket keys and focus traversal behavior remain authoritative.

## Reuse and ownership

`ky_kitchen` owns ticket selection and the operational board composition. The controller exposes a narrow presentation-ready announcement for the explicit selection command; the board screen renders it once. Existing action feedback continues to use `AHInlineNotice`. No duplicate panel-specific live regions, UI atoms, polling or focus manager are added.

## Validation

- Added controller coverage for explicit selection, clock update stability and clearing.
- Added board widget coverage for dispatch, pacing and service-alert selection; each entry point asserts the same single board-owned live-region announcement.
- Added a controller regression proving selecting the already-selected ticket does not notify listeners or emit a duplicate announcement.
- Source-level review completed.
- Flutter/Dart SDK is unavailable in the working environment; formatter, analyzer and widget tests were not run locally. GitHub Actions results remain the merge gate.
