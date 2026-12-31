# F&B Kitchen cross-instance synchronization coordination M35

## Problem

M34 serializes lifecycle transitions within one
`KitchenTicketSyncSession`. Two independently constructed sessions can still
read the same checkpoint, apply the same journal event, or race snapshot
application and checkpoint replacement. A compare-and-set checkpoint alone
does not make arbitrary side effects in `applyEvent` transactional.

## Contract

- `KitchenTicketSyncScopeCoordinator` is a host-owned mutual-exclusion
  contract keyed by `trustedScopeId`.
- Inject the same coordinator instance into every session that can recover the
  same scope within a process. The coordinator wraps the complete recovery
  operation: checkpoint load, snapshot load/application/replacement, replay,
  event application, checkpoint advancement and head verification.
- A coordinator must not release exclusivity until the action has completed or
  failed. It must propagate action failures to the session.
- Different trusted scopes may progress independently; implementations should
  key locks by the exact validated scope identifier.
- A coordinator is optional for source compatibility. If omitted, no
  cross-instance exclusion is claimed; the host must instead ensure equivalent
  atomicity through its durable adapters and idempotent/transactional apply
  handlers.

## Multi-process deployments

An in-memory mutex, static map or isolate-local queue coordinates only the
runtime that owns it. It is not sufficient when multiple processes, containers
or workers can recover the same scope. Such deployments must supply a
distributed/database-backed implementation with bounded lock acquisition,
owner-safe release, lease expiry or crash recovery, and fencing against stale
owners. A lease without fencing is not enough if an expired worker can resume
and write after a replacement owner starts.

The lock is an orchestration boundary, not authorization. Every replay,
snapshot and checkpoint adapter must still enforce trusted-scope access.
Do not share one lock across unrelated tenants/scopes.

## Failure and transaction semantics

- A failed coordinator acquisition/action must fail synchronization; it must
  not be reported as live.
- Apply handlers remain idempotent because a process can fail after applying
  an event but before checkpoint advancement.
- For strict exactly-once effects, the host must atomically commit the
  projection side effect and checkpoint, or use an idempotency key/outbox
  strategy. The session cannot manufacture exactly-once semantics around
  external side effects.
- Snapshot data and its cursor must represent one atomic committed view. Apply
  the snapshot before replacing the checkpoint.
- Checkpoint compare-and-set remains required even when a coordinator is used;
  it protects against writers that bypass the coordinator and detects stale
  ownership.

## Validation

A deterministic two-session regression test shares one coordinator and one
checkpoint. Both sessions start concurrently; only one snapshot is loaded and
the coordinator observes at most one active recovery action.

Flutter/Dart SDK is not available in this execution environment, so tests,
formatting and analysis were not run locally. CI remains the execution gate.


## M36 fencing follow-up

M36 adds the reusable `LeaseCoordinator` and immutable `LeaseFence` in
`alhambra_services`. The current Kitchen M35 callback and checkpoint contracts
do not yet propagate that fence to protected writes. Do not claim stale-worker
safety for Kitchen until the fence is passed into snapshot application, event
projection and checkpoint mutation, and the durable adapters reject stale
fencing tokens atomically. See
[Durable scope lease coordination M36](../DURABLE_SCOPE_LEASE_COORDINATION_M36.md).
