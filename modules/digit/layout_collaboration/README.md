# Alhambra Layout Collaboration

Optional pure-Dart, transport-neutral collaboration contracts for layout hosts.

## Contracts

- `LayoutEditorPresence` and `LayoutPresenceSnapshot`: ephemeral participant/session presence, optional cursor, selected editor-node IDs and active immutable asset reference.
- `LayoutEditLease` and `LayoutEditLeaseRequest`: version-scoped edit ownership with expiry and a monotonically increasing fencing token.
- `classifyLayoutLease`: deterministic ownership/expiry/staleness classification using caller-supplied UTC time and highest observed fencing token.
- `LayoutCollaborationChange`: small version-publication or lease-change notification envelope. Consumers reload authoritative state; events are not document replication.
- `LayoutCollaborationConflict`: expected/actual asset references and host revisions for explicit conflict UX.

## Host responsibilities

This package deliberately has no network, timer, database, auth, Flutter, provider or storage dependency. The host must provide authenticated transport and presence TTL, server-authoritative UTC time, atomic lease acquisition/renewal/release, monotonic fencing-token allocation, tenant/workspace authorization, permission checks, rate limiting, privacy controls, event ordering/deduplication, durable version publication and audit.

A lease expiry alone is not sufficient to authorize a write. Every publication must validate the current lease and fencing token atomically with the existing optimistic asset reference/revision checks from `LayoutCompositeEditSession` and the catalog validation/publication plan from `LayoutCompositePublication`. Never treat a client-side presence snapshot or lease classification as authorization.

Presence and change notifications are hints. On reconnect, gap detection or a version event, reload the authorized catalog and compare the immutable asset reference/revision. Do not replay notifications as authoritative document mutations or silently rebase a stale draft.

The collaboration layer does not replace M36 edit transactions, M37 draft recovery/publication, the asset library version store or host persistence. It defines coordination data only.

## Runtime adapter (M40)

Implement `LayoutCollaborationGateway` in the application/domain host using its authorized realtime transport and persistence APIs. Create one `LayoutCollaborationSession` per active document/editor session:

- `connect` subscribes to change notifications, publishes initial presence and loads the authoritative presence snapshot.
- `publishPresence` and `refreshPresence` update/reload ephemeral participant state.
- `acquireLease`, `renewLease` and `releaseLease` coordinate one exact immutable asset version. Renewal must preserve the fencing token and extend expiry.
- `reconnect` subscribes before snapshot reload and revalidates all locally held leases against the authoritative gateway. A dropped lease means editing/publication must stop until ownership is reacquired.
- `changes` emits deduplicated notifications. Consumers reload authoritative catalog/version state; they must not apply notifications as document patches.
- `close` attempts to release tracked leases and then shuts down local streams.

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
