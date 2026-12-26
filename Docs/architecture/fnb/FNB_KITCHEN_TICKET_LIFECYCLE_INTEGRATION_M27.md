# F&B Kitchen ticket lifecycle integration M27

## Scope

Add one controller-level integration regression that exercises a complete
Kitchen-owned ticket lifecycle from an accepted-order-derived queued ticket
through firing, plating, ready, handoff verification and served closure.

## Verified behavior

- The controller applies only the legal stage transitions in sequence:
  queued → firing → plating → ready → served.
- A ready ticket with a service note cannot be served until its generated
  handoff verification step is completed.
- The successful handoff is archived in the existing bounded handoff audit.
- The closed ticket leaves the active queue and selected-ticket detail, while
  action history retains the applied transition sequence.
- The test uses the existing KitchenBoardController, ticket/action models,
  handoff plan and audit. It adds no lifecycle service, UI primitive, adapter,
  persistence schema or cross-capability dependency.

## Reuse and ownership

ky_kitchen owns preparation-ticket state transitions and handoff verification.
Commerce remains the owner of the accepted sale/order; this test starts at the
Kitchen ticket boundary and does not simulate or duplicate Commerce checkout,
payment or order acceptance. The test reuses the canonical controller and
existing handoff verification/audit behavior.

## Validation status

- Added a focused Flutter test regression.
- Flutter/Dart is unavailable in the authoring environment; local formatter,
  analyzer and test execution were not performed.
- GitHub Actions must execute the test before the change is considered
  validated.

## Related CI findings

The M25 CI investigation identified independent repository-wide blockers:
format drift in existing Kitchen/SQLite package files; stale entries in the
package compatibility baseline; stale/unregistered module catalog entries;
a Python documentation-test syntax error; and compile errors in shared
alhambra_network WebSocket contracts and alhambra_ui filter-chip shape typing.
These are not masked or weakened by this lifecycle test and should be
resolved by their owning package/workflow milestones.
