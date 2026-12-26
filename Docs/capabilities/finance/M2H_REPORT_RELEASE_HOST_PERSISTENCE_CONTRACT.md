# M2-H — Report-release host persistence contract audit

## Status

Architecture and implementation audit only. This milestone does not claim that the host storage adapter provides atomic commit, crash durability, encryption, backup/restore, tenant authorization, or cross-device consistency.

## Existing boundary

The report-release repositories depend on `FinanceSnapshotStore`, obtained from host-injected `FinanceSnapshotStorage`.

- `FinanceSnapshotStorage.scope` exposes trusted tenant and legal-entity identifiers.
- `FinanceSnapshotStorage.forKey(storageKey)` selects a scoped snapshot store.
- `FinanceSnapshotStore.read()` and `write(snapshot)` are asynchronous whole-snapshot operations.
- The port explicitly does not promise atomic posting, encryption, or durable commit semantics.
- Sign-off and distribution use distinct repositories and snapshot keys. They are not one transaction.

The sign-off and distribution snapshot envelopes each contain both their resolution collection and audit-event collection. This is the correct logical unit for a future atomic replacement contract: a resolution change and its corresponding audit evidence must never be committed as separate independent writes.

## Implementation gap found

The local sign-off and distribution repositories currently schedule `unawaited(_queuePersist())` from each synchronous mutation (`upsertResolution`, `appendAuditEvent`, `removeResolution`, and `clear`). Their explicit `persist()` method queues another write.

The awaited notifier operations mutate the repository and then call `persist()`. As a result, one logical awaited mutation can enqueue multiple writes. The notifier awaits the explicit later write, not necessarily the original fire-and-forget write. The queue also recovers from a previous write failure before attempting the next queued snapshot. This can obscure the outcome of an earlier write and creates an unhandled-error risk for fire-and-forget calls.

Therefore, completion of the current notifier's `persist()` call is not sufficient evidence that every write triggered by the logical mutation completed cleanly. M2-H must remove this ambiguity before the host durability contract can be certified.

## Required contract before production claims

1. **Single awaited commit:** one logical report-release mutation produces one awaited repository commit. No persistence side effect may be launched with `unawaited` from a repository mutation used by the awaited application path.
2. **Atomic snapshot replacement:** a host adapter must replace the complete versioned snapshot as one atomic unit, including both resolutions and their audit events. If the adapter cannot guarantee this, it must expose a weaker capability explicitly and the application must not claim atomicity.
3. **Commit result semantics:** `write` resolves only after the adapter's documented commit boundary. The adapter must document whether this means process-visible completion, database transaction commit, filesystem rename, fsync, or a remote service acknowledgement.
4. **Failure semantics:** a failed write must leave the previous committed snapshot readable, or expose a recoverable/indeterminate outcome. It must not report success for a partial write.
5. **Retry identity:** retrying the same logical mutation must not append a second audit event. Use a stable event/mutation identity or retry the already-built immutable snapshot; do not rebuild a new event on retry.
6. **Scope binding:** every read and write is bound to trusted host-provided tenant AND legal-entity scope. Scope must not be accepted from snapshot JSON or UI state.
7. **Version handling:** unsupported schema versions and malformed records fail closed. Migration must be explicit and preserve the previous committed snapshot until the new version is committed.
8. **Independent stores:** sign-off and distribution remain independent stores. No cross-store atomic release commit is implied; a future coordinator would need an explicit saga/compensation or transactional host capability.
9. **Operational guarantees:** encryption/key management, backup/restore, retention, concurrency across processes/devices, and recovery after process termination are host adapter responsibilities and require adapter-specific evidence.

## Acceptance tests

The host adapter and repository contract suite must cover:

- one write per awaited mutation, including clear;
- persisted snapshot contains both the changed resolution and its audit event;
- injected failure before commit preserves the prior readable snapshot;
- failure after an ambiguous remote acknowledgement is recoverable without duplicate audit events;
- retry after failure commits the exact pending logical mutation once;
- concurrent writers cannot silently overwrite a newer committed snapshot (revision/CAS or serialized transaction);
- two tenants and two legal entities cannot read or overwrite one another's keys;
- unknown schema version and malformed audit evidence fail closed without replacing stored data;
- process restart/hydration observes only committed snapshots;
- sign-off and distribution failures remain independently observable.

## Next implementation boundary

First refactor local report-release repositories so mutations are side-effect-free and the awaited application path owns the single persistence call. Preserve legacy synchronous APIs only if their durability semantics are explicitly marked as non-durable or they are migrated to an awaited contract. Then add adapter conformance tests for the concrete host store. Do not invent a new generic database abstraction or claim durability from the interface alone.

## M2-H implementation progress

The local sign-off and distribution repositories now have side-effect-free synchronous mutation methods. They mark in-memory state dirty for hydration-race protection but do not launch writes. The explicit `persist()` call captures one complete versioned snapshot at invocation and queues that snapshot for storage. The awaited notifier remains the owner of the single persistence call for a logical user mutation.

Added focused repository contract tests that assert synchronous mutation starts no hidden write and an explicit persist performs exactly one write containing the complete snapshot envelope. The Accounting workflow now runs these focused repository tests before the broad package analyzer, so legacy package-wide analysis failures do not suppress this narrow validation evidence.

This is an intermediate guarantee only. It does not establish atomic storage replacement, cross-process concurrency control, crash durability, encryption or backup/restore. Those still require concrete host adapter conformance tests.
