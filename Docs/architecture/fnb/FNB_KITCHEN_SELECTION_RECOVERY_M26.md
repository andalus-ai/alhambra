# Kitchen selected-ticket lifecycle recovery M26

Status: **implemented; CI verification pending**

## Decision

When the selected ticket is served, cancelled, removed from the source queue, or otherwise no longer open after a data update, the board clears that ticket selection. It does not silently move the selection to the next priority ticket.

The board retains its station scope. The operator can select another visible ticket, or deliberately clear/change the station filter to access another station. The empty detail panel explains the recovery action.

## Operator feedback and focus

- The previous ticket identity and disposition are included in the existing board-level selection live region.
- The empty detail panel repeats the recovery instruction as visible content.
- No focus manager or automatic focus transfer is introduced. Keyboard traversal and stable ticket keys remain responsible for navigation.
- Existing explicit station/filter changes retain their current preferred-ticket behavior.

## Reuse and ownership

`ky_kitchen` owns ticket selection lifecycle and recovery. `KitchenBoardController` detects loss of the previously selected open ticket during data/action normalization; `KitchenBoardScreen` reuses the M25 live region and `KitchenTicketDetailPanel` empty state. No new UI primitive, queue service, event bus or focus controller is added.

## Validation

- Added controller tests for a removed ticket and for a served selected ticket.
- Added a widget test asserting the visible recovery instruction and live-region semantics.
- Source-level review completed.
- Flutter/Dart SDK is unavailable locally; formatter, analyzer and widget tests were not run. GitHub Actions remains the merge gate.
