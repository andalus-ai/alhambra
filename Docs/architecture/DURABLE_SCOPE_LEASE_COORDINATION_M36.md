# Durable scope lease coordination M36

## Scope and ownership

Cross-instance coordination is shared infrastructure, not an F&B capability.
The reusable contract and orchestration live in `packages/alhambra_services`.
Domain modules own their own recovery semantics and pass the fencing token to
every write adapter that participates in the protected operation.

M35's Kitchen-specific `KitchenTicketSyncScopeCoordinator` remains a
compatibility-level coordination contract. It does not carry a fencing token
into checkpoint, snapshot or event writes and therefore cannot, by itself,
prevent a paused worker from writing after lease expiry. A follow-up adoption
must propagate the M36 fence through all those write boundaries before
claiming stale-worker safety.

## Contract

- `LeaseStorePort.tryAcquire` must atomically acquire only an absent/expired
  scope lease and allocate a durable, monotonically increasing fencing token.
- `renew` must compare scope, owner, opaque lease ID and fencing token, and
  must not resurrect an expired lease.
- `release` must compare the same complete ownership identity. A stale owner
  cannot release a successor's lease.
- The backend owns lease time. Implementations use an authoritative database
  or service clock rather than trusting worker clocks.
- `LeaseCoordinator` bounds acquisition, periodically renews while an action
  runs, and fails closed when renewal or owner-safe release cannot be proven.
- The action receives an immutable `LeaseFence`. Every protected write must
  enforce its fencing token atomically with that write.

## Required backend semantics

A database implementation should use one durable lease record per normalized
scope key, a unique lease ID per acquisition, an owner ID, an expiry timestamp
and a monotonically increasing integer fencing token. Acquisition must be a
single atomic transaction/statement that conditionally claims an expired row
and increments the token. Renewal and release use compare-and-set predicates
over the complete owner generation.

A protected write must reject a fencing token lower than the highest token
already accepted for the same scope in the same transaction as the write. A
separate read-then-write check is racy. This fencing requirement is what stops
an old process that resumes after its lease has expired and a successor has
acquired the scope.

The lease is an orchestration primitive, not authorization. Every adapter must
still enforce trusted-scope access. Scope keys must be canonical and
tenant-partitioned; never accept an arbitrary caller-supplied key as proof of
membership or permission.

## Failure semantics

- Acquisition timeout raises `LeaseUnavailableException`; the action is not
  invoked.
- Renewal failure or a changed ownership generation raises
  `LeaseLostException` after the action settles. The action may have performed
  effects before loss was detected; callers must reconcile authoritative state
  rather than blindly replay.
- A lease coordinator cannot forcibly cancel a paused isolate/process. Fencing
  at the durable write boundary is mandatory.
- Release failure is treated as uncertain ownership and fails the operation;
  backend expiry is the eventual cleanup mechanism.
- Idempotency and transactional side-effect/checkpoint coupling remain
  necessary. A lease does not create exactly-once delivery.

## Numou integration decision

The existing `alhambra_numou` client reuses Alhambra networking and has a
build-time contract catalog. That catalog explicitly models pinned contracts;
it does not imply a server-side contract-discovery endpoint. No verified
Numou lease acquire/renew/release REST contract was found in the inspected
integration surface. M36 therefore does not invent `/leases` routes or claim
that a Numou server can already satisfy this port.

Numou remains the default backend integration. The production Numou adapter
must be added only after the owning Numou service publishes a versioned
contract that guarantees atomic acquisition, monotonic fencing, non-resurrecting
renewal, owner-safe release and fenced writes. Alternative backend adapters
remain injectable.

## Validation

Tests exercise bounded contention, lease renewal during long work, expiry and
successor fencing, stale-owner renewal/release rejection, and fail-closed
renewal errors using a test-only in-memory store. These tests validate the
coordinator algorithm, not database durability or cross-process behavior.

Flutter/Dart SDK is unavailable in this execution environment; tests,
formatting and analysis were not run locally. A real backend conformance suite
and multi-process integration test remain required before production claims.
