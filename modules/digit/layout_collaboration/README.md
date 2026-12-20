# Layout collaboration

Optional pure-Dart, transport-neutral collaboration contracts for layout hosts.

- `LayoutEditorPresence` and `LayoutPresenceSnapshot` describe ephemeral editor presence.
- `LayoutEditLease` and `classifyLayoutLease` describe fenced edit ownership.
- `LayoutCollaborationChange` is an invalidation notification; consumers reload authoritative state rather than applying it as a document patch.
- `LayoutCollaborationConflict` carries expected/actual asset references and host revisions for explicit conflict UX.
- `LayoutCollaborationEventCursor` validates host-assigned per-document event continuity against an authoritative snapshot checkpoint.

## Host responsibilities

The host owns identity, tenant/workspace scope, authorization, persistence, event sequencing, snapshot consistency, buffering, replay and transport. Lease ownership and fencing must be checked atomically at every write and again in the durable publication transaction.

Presence and change notifications are hints. On reconnect, gap detection or a version event, reload authorized catalog/version state and compare immutable asset references/revisions. Do not replay notifications as document mutations or silently rebase a stale draft.

## Event continuity (M42)

The host assigns a monotonically increasing sequence per document (or equivalent opaque ordered cursor) and pairs each authoritative snapshot with the exact stream checkpoint it represents. Establish the cursor only after loading that snapshot/checkpoint consistently.

For each event, call `observe` with its host-assigned sequence and stable change ID:

- `accepted`: exactly the next sequence; the cursor advances.
- `duplicate`: the same sequence and change ID was accepted within the retained duplicate window; ignore it.
- `gap`: one or more events are missing; do not advance or apply the notification. Request authoritative replay or a fresh snapshot.
- `outOfOrder`: stale, conflicting or older-than-retained event; do not apply it and reconcile with the host.
- `uninitialized`: no authoritative checkpoint exists; do not process incrementally.

The cursor retains a bounded window (default 512) of accepted sequence/change-ID pairs. Events older than that window are conservatively classified as out-of-order and require reconciliation. A new authoritative checkpoint resets that history. The host remains responsible for durable idempotency and replay; this in-memory window is not a persistence guarantee.

A snapshot and its checkpoint must be atomic from the host's perspective. Subscribe-before-snapshot alone does not prove continuity: buffer events while obtaining the snapshot/checkpoint, discard buffered events at or below the checkpoint, then process only contiguous events above it. If the host cannot provide ordered cursors and replay/snapshot recovery, treat notifications only as invalidation hints and reload authoritative state on every notification/reconnect.

Never infer order from timestamps, local clocks, arrival order across reconnects, or locally generated counters. This cursor is a deterministic validation primitive, not persistence, a replay engine, automatic conflict resolution or document replication. Keep stale revision handling explicit; never silently merge or rebase drafts.


## Sequenced gateway contract (M43)

Hosts that can guarantee ordered event continuity may additionally implement
`LayoutSequencedCollaborationGateway`. This is an opt-in extension of the
existing gateway, so current host adapters remain source compatible.

- `watchSequencedChanges` emits the original host-assigned per-document
  sequence with each existing invalidation notification. Retries retain the
  same sequence; clients never assign or infer it.
- `loadSequencedSnapshot` returns presence and the exact event checkpoint
  represented by that snapshot as one consistent read. A separately loaded
  presence snapshot and cursor value do not satisfy this guarantee.
- The checkpoint is nonnegative; event sequences are positive. Sequence
  assignment, transactional snapshot consistency, replay and durable
  idempotency remain host responsibilities.

This milestone defines the stronger host port only. Session buffering,
checkpoint installation and contiguous event delivery are a separate runtime
integration step; until then, consumers must not assume that implementing this
interface automatically changes legacy session behavior.
The host schedules renewal and reconnect attempts and supplies server-authoritative UTC timestamps. No timers or local clock are hidden in this package. A gateway must atomically enforce identity, tenant/workspace scope, permissions and fencing tokens on every lease operation and again in the durable publication transaction. Integrate that check with M36 optimistic revision validation and M37 catalog validation plus M39 prepare/complete/abort publication; a client-side lease is never sufficient authorization.


## Session lifecycle race safety (M41)

The runtime session invalidates pending work whenever reconnect supersedes the
current connection or close begins. Async gateway results are accepted only
when their captured lifecycle epoch is still current and the session remains
connected.

- A lease key can have only one acquire, renew or release operation in flight.
  Overlapping requests fail immediately instead of racing local lease state.
- A lease acquired after its session was superseded is never registered locally;
  the session attempts best-effort release and relies on host expiry if cleanup
  fails.
- A renewal result arriving after reconnect/close is not installed. If it still
  carries this session's fencing token, the session attempts best-effort release.
- Close moves the session to `closed` synchronously, rejects new work, drains
  in-flight operations, releases the final tracked lease set and closes streams.
  Repeated close calls share the same completion future.
- Stream callbacks from an older connection epoch cannot change current state
  or emit stale notifications.

Never infer order from `occurredAt`, local clocks, arrival order across reconnects, or locally generated counters. This cursor is a deterministic validation primitive, not persistence, a replay engine, automatic conflict resolution or document replication. Keep stale revision handling explicit; never silently merge or rebase drafts.


## Session integration (M43)

When the host can provide an authoritative per-document sequence, pass the sequence paired with the initial authoritative snapshot as `initialChangeSequence` to `connect`. Every change notification must carry that host-assigned `sequence`. The session emits only contiguous events; exact duplicates are ignored. A missing sequence, gap, stale event or conflicting sequence moves the session to `reconnectRequired` and stops further event emission.

A sequence-mode reconnect must pass `snapshotChangeSequence` paired with the refreshed authoritative snapshot. Events received while the session is connecting are buffered, then evaluated against the newly established checkpoint. If a gap occurs while draining the buffer, processing stops and the remaining buffered events are discarded; the host must fetch a new authoritative snapshot/checkpoint before reconnecting again.

Legacy transports may omit sequences and retain change-ID deduplication, but they are invalidation-only and do not provide continuity guarantees. Do not mix sequenced and unsequenced events in sequence mode. This package does not provide replay storage or automatic recovery; the host owns those operations and explicit stale-revision conflict resolution.
These protections prevent stale client-side state; they do not replace atomic
host-side fencing-token validation on every durable write. If best-effort
release fails, the authoritative host lease must expire naturally.


## Sequenced event continuity (M42–M44)

When a host implements `LayoutSequencedCollaborationGateway`, the session
subscribes before loading the atomic snapshot/checkpoint pair and buffers
notifications until that pair is installed. It then discards events represented
by the checkpoint and accepts only contiguous host-assigned sequences.
Duplicates are ignored using the bounded cursor history.

A gap, stale event or stream failure moves the session to
`reconnectRequired`; notifications after that point are not emitted. The host
must replay or provide a newer consistent snapshot/checkpoint during reconnect.
The session never applies notifications as document patches. Legacy gateways
remain supported as invalidation-only streams.

M44 integrates continuity with M41 lifecycle epochs: reconnect/close and
continuity failures invalidate stale callbacks and in-flight operations. The
host remains responsible for atomic snapshot consistency, ordered replay,
authorization, sequence allocation and durable idempotency.


## Bounded replay contract (M45)

Hosts that implement `LayoutReplayableCollaborationGateway` additionally expose bounded replay after a client cursor. The result is validated as either:

- `available`: every sequence in the exclusive range `(requestedAfterSequence, highWatermark]` is present exactly once and in order; or
- `unavailable`: no partial events are returned, and the caller must obtain a fresh atomic snapshot/checkpoint.

The high-watermark belongs to the same consistent replay read as the returned events. Hosts own retention, authorization and the replay/live handoff; a client must not assume that a live subscription alone closes a replay race. Replay notifications remain invalidation hints, not document patches. This milestone defines the host port and its validated result; it does not add a transport, persistence engine or hidden retry loop.


## Replay-assisted reconnect (M46)

When the host implements `LayoutReplayableCollaborationGateway`, a sequenced session reconnects by subscribing to live events first, then requesting the complete replay range after its last accepted cursor. Replay events are delivered through the same contiguous cursor as live events.

The session buffers live notifications while replay is pending. Once replay reaches its atomically sampled high-watermark, buffered notifications at or below that watermark are discarded as overlap; notifications above it must continue contiguously. A gap or conflicting event aborts the reconnect and leaves the session in `reconnectRequired`.

If the host reports replay unavailable, the session discards no partial replay (the contract forbids one) and loads a new atomic snapshot/checkpoint. Legacy and sequenced-but-non-replayable gateways continue to use snapshot recovery. Presence is refreshed independently because it is ephemeral; it is not used as an event checkpoint.

Replay is still an invalidation stream, not document replication. The host owns stable sequence assignment, replay retention, authorization, and the atomic replay/live handoff guarantee.


## Host adapter conformance suite (M47)

Replay-capable host adapters can reuse
`test/support/layout_collaboration_gateway_conformance.dart` from their own
package tests. Implement
`LayoutCollaborationGatewayConformanceFixture` using the host's production
commit/publication path, deterministic reset, replay-retention controls and
live-delivery barriers, then call
`defineLayoutCollaborationGatewayConformance` with a valid change factory.

The suite checks monotonic contiguous sequence allocation, stable sequence
identity on retry, snapshot/checkpoint agreement, exclusive complete replay,
live sequence preservation, explicit unavailable replay without partial
events, and a concurrent replay/live handoff. The handoff test subscribes and
waits for host-side subscription readiness before racing replay with commits;
it then verifies that the union of replay and delivered live events contains
every committed sequence with the same stable change ID. Overlap between the
two channels is allowed and expected to be deduplicated by the session cursor.

The fixture's `waitForLiveSubscription`, `armReplayReadBarrier`,
`waitForReplayReadBarrier`, `releaseReplayReadBarrier` and
`flushLiveDelivery` methods are test synchronization barriers, not production
APIs. The replay barrier pauses the response only after the host has sampled
the event range and high-watermark from one consistent read boundary. This
lets the test commit additional events strictly after that watermark and prove
the live channel delivers them. Implement barriers against the actual adapter;
do not replace them with arbitrary sleeps.

This behavioral suite cannot prove database isolation or authorization. Each
adapter must additionally test snapshot/replay transactions under concurrent
writes, tenant/workspace/document authorization boundaries and durable
idempotency against its real persistence and identity adapters.


## Host lease fencing conformance (M49)

Host adapters can reuse
`test/support/layout_collaboration_lease_conformance.dart` to verify lease
ownership behavior against their production gateway and persistence path.
Implement `LayoutCollaborationLeaseConformanceFixture` with a controllable
authoritative host clock and a deterministic concurrent-acquire barrier.

The suite checks that concurrent acquisitions yield one owner, fencing tokens
increase after release or expiry, delayed stale release cannot affect a
successor, stale renewal is rejected, and repeated release is harmless.
Barriers must coordinate the real adapter transactions; do not use sleeps or
client-side serialization as evidence of atomic storage behavior.

This generic suite does not prove transaction durability, tenant/document
authorization, or enforcement of the fencing token at content publication.
Each host must additionally test that every write atomically verifies the
current owner and fencing token in the same transaction as the durable write.


## Atomic fenced publication contract (M50)

Hosts that publish collaborative edits should implement the optional
`LayoutFencedPublicationGateway`. Its request binds the exact document,
current immutable asset version, expected host revision, lease/fencing token,
next immutable asset version, content digest and idempotency key.

The host first authenticates and authorizes the caller for the tenant/document,
then checks the idempotency record before lease/revision validation so an exact
retry can return its original result even after the lease expires or the asset
advances. The idempotency key must be bound to the full normalized command
identity (document, actor, expected asset/revision, target version, source
revision, changed-part set and content digest); same key with any different
command is a conflict. For a new command, the host must verify active lease
ownership and fencing token plus expected version/revision in the same
transaction that commits the new immutable version and appends its sequenced
event/outbox record. A lease check followed by a separate write is not safe.

Outcomes are explicit: `published`, `alreadyPublished`,
`revisionConflict`, `leaseRejected`, or `idempotencyKeyConflict`.
A retry with the same key and same digest returns the original committed
version. Reusing a key with a different digest must not mutate state.
Revision conflicts return the current authoritative asset and revision.
Never silently rebase or overwrite.

This is a host port, not a persistence implementation. The conformance suite
in `test/support/layout_collaboration_fenced_publication_conformance.dart`
must be bound to the real transaction/write path before an adapter can claim
fencing guarantees. The transport-neutral package cannot prove storage
isolation, durability or outbox atomicity by itself.


## Complete idempotency command identity (M51)

A durable idempotency key identifies the complete normalized publication
command, not just its content digest. The host must compare the authenticated
actor, document, expected asset/version and revision, target immutable version,
source revision, changed-part set and content digest. A retry that changes any
one of these fields is an idempotency-key conflict, even if the content digest
is unchanged and even if the changed request would otherwise fail lease or
revision validation.

The fenced-publication conformance suite includes same-key/same-digest
mismatches for actor, expected revision, source revision and changed-part set.
Each mismatch must leave the authoritative asset, revision and durable
publication event/outbox count unchanged. Bind this suite to the actual
transaction and durable event path; an in-memory fake is not evidence of
storage atomicity.


## Host persistence boundary audit (M52)

The collaboration package is a host port, not a storage implementation.
See [LAYOUT_COLLABORATION_HOST_PERSISTENCE_BOUNDARY_M52.md](../docs/LAYOUT_COLLABORATION_HOST_PERSISTENCE_BOUNDARY_M52.md)
for the repository reuse audit, ownership map, required atomic publication
boundary and real-database acceptance suite.

Do not adapt the generic resource transaction manager, in-memory database or
POS outbox into layout persistence by assumption. Select and trace the actual
layout-owning application host first. Durable publication requires one
authoritative transaction for fencing, expected revision, immutable asset
version, idempotency result and sequenced outbox record.


## Product composition boundary (M54)

The retired standalone Kaysir application is not the target host. Alhambra
products select capabilities and compose them at each product/runtime boundary.
The Restaurant spatial domain remains in `modules/fnb/ky_restaurant`; Digit
provides neutral layout/editor/collaboration contracts; each product selects
local, hosted or hybrid persistence/transport adapters and injects trusted
identity/tenant context. Do not add a universal host, second plugin manager or
unconsumed storage adapter. See
[LAYOUT_COLLABORATION_PRODUCT_COMPOSITION_M54.md](../docs/LAYOUT_COLLABORATION_PRODUCT_COMPOSITION_M54.md)
for the ownership map and production adapter gate.
