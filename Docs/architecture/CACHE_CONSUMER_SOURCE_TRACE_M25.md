# Generic cache consumer source trace M25

## Status

M25 deepens the bounded M22/M23 review with a direct source trace of the highest-risk cache-like application persistence path: the Alhambra app's ObjectBox session/transcript/attachment manager. It does not claim a complete trace of all M24 lexical candidates or a generic-cache consumer migration.

M24's CI scanner completed successfully on the merged main commit and reported:
- 6,177 authored Dart files scanned;
- 64 candidate files;
- 53 files importing the public `alhambra_data` library;
- 80 generic-cache symbol occurrences;
- 19 possible `.clear()` calls;
- zero scanner read errors.

These are lexical counts, not runtime consumers. The scanner report was uploaded as the `alhambra-cache-consumer-inventory` Actions artifact. The package-architecture job itself failed in the pre-existing package-dependency audit because it reported new and stale undeclared-dependency baseline entries; the cache scanner's four unit tests passed and its report upload succeeded. No cache-specific failure was present in the inspected job log.

## Source trace: ObjectBox session and transcript persistence

### Storage composition

`alhambra_app/lib/services/objectbox/object_store.dart` defines a process-wide singleton `ObjectBoxStore`. It opens one ObjectBox database below the application documents directory at `alhambra_data`, then exposes boxes for sessions, chat entries, attachments, settings and metrics.

`alhambra_app/lib/services/objectbox/object_cache_manager.dart` is also a singleton and obtains the shared store through `ObjectBoxStore()`. The manager writes and queries ObjectBox boxes directly; it does not implement or inject the generic `Cache` contract. Therefore `CacheNamespace` and `CacheKeyScope` cannot partition its existing queries.

### Entity ownership fields

| Entity | Persisted relationship / identifier | Missing ownership dimension |
|---|---|---|
| `SessionEntity` | Indexed `sessionId` and `projectId`. | No tenant ID or authenticated-principal ID. |
| `ChatEntryEntity` | Indexed `entryId` and `sessionId`. | No tenant/principal ID; relies on session association. |
| `AttachmentEntity` | Indexed `chatEntryId`. | No tenant/principal ID; relies on chat-entry/session association. |

The `projectId` on sessions is useful project ownership metadata, but it is not evidence of tenant identity. It must not be substituted for a trusted Numou organization ID.

### Query and invalidation trace

The inspected manager performs these operations directly against the global boxes:

- Session writes and updates identify existing rows by `sessionId`.
- `getCachedSession(sessionId)` reads by `sessionId` only.
- `getCachedSessions()` reads the full session box without a project, principal or tenant predicate.
- Transcript replacement and retrieval query chat entries by `sessionId` only.
- Attachment reads/deletes query by `chatEntryId` only, inheriting the parent relationship rather than carrying an independent owner.
- `clearOldCaches()` selects sessions by `lastActiveAt`, then deletes their transcript and attachments through the session relationship.
- `clearAllCache()` removes every chat-entry, attachment and session row from the shared boxes. It is a global destructive operation, not a tenant-scoped invalidation method.

This source trace confirms that ObjectBox is not a generic Cache implementation and that the current entity/query model does not establish tenant isolation. It does not establish whether the app currently runs with a Numou tenant context or whether session IDs are globally unique; those facts must be verified at the host composition root before any migration.

## Other persistence boundaries retained

- `packages/alhambra_commerce_pos_storage/lib/src/pos_order_save_outbox_snapshot_store.dart` is a dedicated host-owned single-snapshot read/write port. It has no tenant parameter and makes no atomicity, encryption or durability guarantee. It is not a generic cache. A host implementation must define its own trusted store/business ownership and migration before supporting multiple tenants.
- `packages/alhambra_data_prefs` and `packages/alhambra_data_sembast` expose `KeyValueStore` adapters, not `Cache`.
- The demo Hive store remains a separate demo-profile contract with its own box and plugin key namespace.
- The generic cache contract and approved Memory/SQLite partitioned adapters remain the only surfaces to which the M18-M21 namespace design directly applies.

## Decision

**Do not wrap ObjectBox in `CacheNamespace` or `CacheKeyScope` and do not claim that the current ObjectBox manager is tenant-safe.** A wrapper would not add tenant predicates to ObjectBox queries, alter persisted entity keys or repair legacy records.

No existing host persistence surface is approved for a mechanical generic-cache migration by this source trace. The correct next step for ObjectBox is a separate schema/repository ownership design, not a cache adapter shim.

## Requirements before an ObjectBox tenant migration

1. Trace the actual host composition root and every manager call site. Confirm when authenticated principal and validated active tenant context become available, and whether the store is used before login, across sign-out, or in demo/offline profiles.
2. Define whether sessions are owned by principal, project, tenant or a composite. Obtain every identifier from trusted context; do not infer tenant from `projectId`, route state or display metadata.
3. Design tenant/principal ownership for sessions and a query-safe relationship for chat entries and attachments. Ensure every read, update, delete, search, preload and maintenance path applies the same ownership boundary.
4. Define a versioned ObjectBox migration for existing rows. Legacy rows without trusted ownership must remain explicitly unscoped/quarantined or be assigned only through a verified mapping. Never stamp the currently selected tenant onto all historical rows.
5. Test two tenants with colliding `sessionId`, `projectId`, `entryId` and attachment relationships; verify list/read/write/delete/search/cleanup cannot cross boundaries.
6. Test tenant switch, sign-out, offline restart, migration interruption/retry, rollback and failure recovery. A global `clearAllCache()` must not be used as a tenant cleanup substitute.
7. Keep backend authorization authoritative. Local ObjectBox partitioning is not authorization or encryption.

## CI and follow-up

The M24 scanner tests passed in the Package Architecture Guardrails job. The same job failed in the existing package dependency audit, which reported dependency-baseline drift in legacy modules; that failure is independent of the scanner and should be handled as a separate dependency-governance task. The source-dependency graph and cache-consumer inventory artifacts were still generated/uploaded.

The M24 lexical candidate list still needs a complete import-to-constructor/DI/call-site trace. Its counts must not be interpreted as 53 runtime cache consumers or 19 confirmed cache clears. Continue only when the full report can be reviewed and each candidate's concrete type and owner are established.

## Related milestones

- M18: partitioned cache namespace contract.
- M19: persistent SQLite partitioned cache adapter.
- M20: tenant cache invalidation on switch/sign-out.
- M21: capability-owned key scopes.
- M22: bounded cache ownership consumer audit.
- M23: repository tree/source inventory.
- M24: automated lexical consumer inventory.
