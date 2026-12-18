# Alhambra Layout Collaboration

Optional pure-Dart, transport-neutral collaboration contracts for layout hosts.

## Contracts

- `LayoutEditorPresence` and `LayoutPresenceSnapshot`: ephemeral participant/session presence, optional cursor, selected editor-node IDs and active immutable asset reference.
- `LayoutEditLease` and `LayoutEditLeaseRequest`: version-scoped edit ownership with expiry and a monotonically increasing fencing token.
- `classifyLayoutLease`: deterministic ownership/expiry/staleness classification using caller-supplied UTC time and highest observed fencing token.
- `LayoutCollaborationChange`: small version-publication or lease-change notification envelope. Consumers reload authoritative state; events are not document replication.
- `LayoutCollaborationConflict`: expected/actual asset references and host revisions for explicit conflict UX.
- `LayoutCollaborationEventCursor`: validates host-assigned per-document event continuity against a checkpoint paired with an authoritative snapshot.

## Host responsibilities

This package deliberately has no network, timer, database, auth, Flutter, provider or storage dependency. The host must provide authenticated transport and presence TTL, server-authoritative UTC time, atomic lease acquisition/renewal/release, monotonic fencing-token allocation, tenant/workspace authorization, permission checks, rate limiting, privacy controls, event ordering/deduplication, durable version publication and audit.

A lease expiry alone is not sufficient to authorize a write. Every publication must validate the current lease and fencing token atomically with the existing optimistic asset reference/revision checks from `LayoutCompositeEditSession` and the catalog validation/publication plan from `LayoutCompositePublication`. Never treat a client-side presence snapshot or lease classification as authorization.

Presence and change notifications are hints. On reconnect, gap detection or a version event, reload the authorized catalog and compare the immutable asset reference/revision. Do not replay notifications as authoritative document mutations or silently rebase a stale draft.

## Runtime adapter (M40)

Implement `LayoutCollaborationGateway` in the application/domain host using its authorized realtime transport and persistence APIs. Create one `LayoutCollaborationSession` per active document/editor session. The host schedules renewal and reconnect attempts and supplies server-authoritative UTC timestamps. No timers or local clock are hidden in this package.

## Event continuity (M42)

The host must assign a monotonically increasing sequence per document (or an equivalent opaque, ordered cursor) and pair every authoritative snapshot with the exact stream checkpoint it represents. Use `LayoutCollaborationEventCursor.establishSnapshotCheckpoint` only after that snapshot/checkpoint pair is loaded consistently.

For each event, pass its host-assigned sequence and stable change ID to `observe`:

- `accepted`: exactly the next event; it is safe to advance the in-memory cursor.
- `duplicate`: the same sequence and change ID already accepted; ignore it.
- `gap`: one or more events are missing; do not advance or apply the notification. Stop incremental processing and request authoritative replay or a fresh snapshot from the host.
- `outOfOrder`: stale or conflicting sequence; do not apply it and reconcile with the host.
- `uninitialized`: no authoritative checkpoint has been established; do not process the event incrementally.

A snapshot and its checkpoint must be atomic from the host's perspective. Subscribe-before-snapshot alone does not prove continuity: buffer events while obtaining the snapshot/checkpoint, discard buffered events at or below the checkpoint, then process only contiguous events above it. If the host cannot provide ordered cursors and replay/snapshot recovery, treat notifications only as invalidation hints and reload authoritative state on every notification/reconnect.

Never infer order from `occurredAt`, local clocks, arrival order across reconnects, or locally generated counters. This cursor is a deterministic validation primitive, not persistence, a replay engine, automatic conflict resolution or document replication. Keep stale revision handling explicit; never silently merge or rebase drafts.


## Session integration (M43)

When the host can provide an authoritative per-document sequence, pass the sequence paired with the initial authoritative snapshot as `initialChangeSequence` to `connect`. Every change notification must carry that host-assigned `sequence`. The session emits only contiguous events; exact duplicates are ignored. A missing sequence, gap, stale event or conflicting sequence moves the session to `reconnectRequired` and stops further event emission.

A sequence-mode reconnect must pass `snapshotChangeSequence` paired with the refreshed authoritative snapshot. Events received while the session is connecting are buffered, then evaluated against the newly established checkpoint. If a gap occurs while draining the buffer, processing stops and the remaining buffered events are discarded; the host must fetch a new authoritative snapshot/checkpoint before reconnecting again.

Legacy transports may omit sequences and retain change-ID deduplication, but they are invalidation-only and do not provide continuity guarantees. Do not mix sequenced and unsequenced events in sequence mode. This package does not provide replay storage or automatic recovery; the host owns those operations and explicit stale-revision conflict resolution.
