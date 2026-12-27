# Cache ownership consumer audit M22

## Status

This is a source-review snapshot, not a claim that every repository cache
consumer has been exhaustively discovered or migrated. The repository's
GitHub code-search index did not return usable source matches during this
audit, so findings below are limited to the files and composition paths
explicitly inspected. Re-run the consumer inventory before broad adoption or
release.

## Purpose

M18 introduced partitioned cache contracts, M19 added a persistent SQLite
implementation, M20 connected tenant invalidation to tenant switch/sign-out,
and M21 added capability-owned key scopes within one namespace.

M22 checks whether those contracts have existing consumers that should be
migrated now. The objective is correct ownership, not maximizing the number of
call sites wrapped in `CacheNamespace` or `CacheKeyScope`.

## Inspected surfaces and classification

| Surface | Current contract/storage | Ownership assessment | M22 decision |
|---|---|---|---|
| `packages/alhambra_data/lib/src/cache/*` | `Cache`, `PartitionedCache`, `CacheNamespace`, `CacheKeyScope`, `MemoryCache` | Generic cache infrastructure; namespace and owner scopes are explicit caller responsibilities. | Keep neutral. Do not add Numou identity to this package. |
| `packages/alhambra_data_sqlite/lib/src/sqlite3_cache.dart` | `Sqlite3Cache implements PartitionedCache` | Persistent cache adapter; namespace invalidation is implemented by the adapter. | Keep as optional adapter; no claim that all host platforms or cross-process users are supported. |
| `packages/alhambra_numou/lib/src/tenancy/numou_tenant_cache_lifecycle.dart` | Tenant ID maps to one partition namespace. | Tenant lifecycle integration, not a general-purpose cache owner. | Keep invalidation at tenant boundary; capability scopes remain children inside that namespace. |
| `alhambra_app/lib/core/demo/*` | Dedicated Hive demo box and `DemoDataStore`; contributor keys use `plugin/<id>/...`. | Separate demo profile storage with host-managed plugin key namespaces. | Already explicitly isolated. Do not wrap it in Numou tenant cache scopes. |
| `packages/alhambra_data_prefs` | `SharedPrefsKeyValueStore implements KeyValueStore`. | Generic preference key/value adapter, not the `Cache` contract. | Do not reclassify preferences as cache or claim tenant isolation. Callers must own/version their keys. |
| `packages/alhambra_data_sembast` | `SembastKeyValueStore implements KeyValueStore`. | Generic key/value persistence, not the `Cache` contract. | Do not wrap it as a cache without a separate, explicit contract and migration. |
| `packages/alhambra_commerce_pos_storage` | `POSOrderSaveOutboxSnapshotStore` single snapshot port. | Host-owned POS outbox snapshot persistence; not a general cache. | Keep out of tenant cache API. Tenant partitioning belongs in the concrete host adapter/schema when the host contract supplies trusted ownership. |
| `alhambra_app/lib/services/objectbox/object_cache_manager.dart` and ObjectBox entities | Legacy session, transcript and attachment persistence. Session records include `projectId`; no tenant/principal ownership field appears in the inspected entity. | Application-local persistence, not an implementation of Alhambra's generic `Cache`. The inspected host bootstrap does not establish a Numou tenant context for this store. | Do not retrofit `CacheKeyScope` or claim tenant safety. Before account/tenant-aware reuse, define trusted principal/tenant ownership, migration, query filters and lifecycle cleanup at the ObjectBox schema/repository owner. |

## Findings

1. **No safe generic-cache consumer migration was justified by the inspected
   host paths.** The visible host stores are dedicated profile storage,
   key/value persistence, a domain-specific outbox snapshot or ObjectBox
   application persistence. They do not implement the generic `Cache`
   interface.
2. **Tenant cache lifecycle is currently an opt-in composition capability.**
   A host must explicitly compose a `PartitionedCache`, a tenant
   `CacheNamespace`, feature `CacheKeyScope` views and the Numou tenant
   lifecycle callback. Merely depending on `alhambra_data` does not make a
   store tenant-aware.
3. **A tenant identifier must come from the validated active tenant context.**
   Do not construct namespaces from a route parameter, untrusted preference,
   display label or caller-provided header.
4. **Project, user, device, demo-profile and tenant are different ownership
   dimensions.** Do not substitute one identifier for another. If a cache
   needs multiple dimensions, define a stable, versioned composition rule at
   its owner rather than relying on ad-hoc concatenation.
5. **ObjectBox needs a separate ownership migration before tenant-aware reuse.**
   The inspected session entity contains a project ID but no tenant/principal
   ID. Adding a cache wrapper would not filter ObjectBox queries or migrate
   persisted rows and would therefore create false confidence.
6. **Audit completeness is limited.** The repository-wide code-search index
   was unavailable to this review. A full consumer inventory still requires
   source-level search and import/call-site tracing, especially across legacy
   modules and generated/host composition code.

## Required adoption pattern for a real tenant-aware cache consumer

At the application composition root:

1. Select the existing approved `PartitionedCache` adapter.
2. Obtain the tenant ID from the active, validated Numou tenant context.
3. Create exactly one tenant `CacheNamespace` for that tenant and backing
   cache.
4. Inject each capability only its stable, unique `CacheKeyScope` view.
5. Keep the parent namespace and tenant lifecycle callback at the composition
   boundary; feature services must not receive the parent cache or global
   cache.
6. Wire `NumouTenantCacheLifecycle.invalidateTenant` to the same
   `NumouTenantContextManager` used by the authenticated session.
7. Verify switch, sign-out, stale request, failure and restart behavior at the
   adapter/host layer. Cache clearing is not authorization and does not cancel
   server-side effects.

Use stable capability IDs such as `commerce.catalog` or `crm.contacts`.
Do not put tokens, credentials or personal data in namespace/scope names.
Keep global, user/device, project and tenant stores separate unless an owning
contract explicitly defines a composite partition.

## Exit criteria for follow-up migration

A consumer may be migrated only when all of the following are known:

- its data classification and actual owner (global, device, principal,
  project, tenant or capability);
- the trusted source and lifecycle of every partition identifier;
- the concrete adapter's scoped invalidation and durability guarantees;
- old-key/schema migration and rollback behavior;
- all read, write, remove, clear, preload and background-worker call sites;
- tenant-switch/sign-out races and stale-result handling;
- tests proving that another tenant, capability and global data remain intact;
- documentation and catalog registration at the canonical owner.

Do not add a repository-wide lint that bans unscoped `Cache` use until the
consumer inventory can distinguish legitimate global caches from
tenant-owned data. Enforce scope through composition and narrow injected
interfaces first; add static enforcement only when the rule can be expressed
without false positives.

## Related milestones

- M18: partitioned cache namespace contract.
- M19: persistent SQLite partitioned cache adapter.
- M20: tenant cache invalidation on switch/sign-out.
- M21: capability-owned key scopes within a tenant namespace.
