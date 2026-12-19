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
