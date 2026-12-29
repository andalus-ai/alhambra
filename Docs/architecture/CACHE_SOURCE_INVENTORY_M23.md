# Cache source inventory and migration decision M23

## Status and scope

This milestone replaces the path-only snapshot in M22 with a repository-tree census and direct source inspection of the cache contracts and the principal persistence surfaces identified by that census. The recursive Git tree was complete (`truncated=false`): 11,991 entries and 7,159 Dart/Markdown/YAML blobs. A filename/path filter found 214 paths containing cache, storage, store, session or tenant terms.

This is a bounded source inventory, **not a claim that every Dart call site importing or invoking a cache has been exhaustively traced**. GitHub's code-search index returned no usable results for `CacheKeyScope`, `CacheNamespace`, `PartitionedCache`, `implements Cache` or `MemoryCache(`. The path census and inspected source files are reproducible evidence, but filename filtering cannot discover arbitrary consumers. A local checkout/source grep plus import graph remains necessary for a complete call-site inventory.

## Canonical generic cache API

| Source | Verified implementation / behavior | Ownership |
|---|---|---|
| `packages/alhambra_data/lib/src/cache/cache.dart` | `Cache` exposes get/put/remove and global `clear()`. | Neutral contract. |
| `packages/alhambra_data/lib/src/cache/partitioned_cache.dart` | Optional partition-specific extension of Cache. | Neutral adapter capability. |
| `packages/alhambra_data/lib/src/cache/cache_namespace.dart` | `CacheNamespace implements Cache`; scoped methods delegate to the supplied `PartitionedCache`; clear calls only `clearNamespace`. | Explicit owner partition. |
| `packages/alhambra_data/lib/src/cache/cache_key_scope.dart` | Key-prefix view for a capability; no clear method. | Capability owner within a parent cache view. |
| `packages/alhambra_data/lib/src/cache/memory_cache.dart` | `MemoryCache implements PartitionedCache`; global string keys and namespaced record keys are distinct map-key types. | In-process adapter. |
| `packages/alhambra_data_sqlite/lib/src/sqlite3_cache.dart` | `Sqlite3Cache implements PartitionedCache`; tagged global/tenant scopes, SQL namespace deletion, TTL and explicit codec. | Persistent optional adapter. |
| `packages/alhambra_numou/lib/src/tenancy/numou_tenant_cache_lifecycle.dart` | `NumouTenantCacheLifecycle` calls `clearNamespace(tenantId)`. | Optional tenant lifecycle bridge. |

The generic cache APIs are exported by `packages/alhambra_data/lib/alhambra_data.dart`. No Numou dependency belongs in that neutral package.

## Inspected persistence surfaces that are not generic Cache consumers

| Source | Direct source evidence | Decision |
|---|---|---|
| `alhambra_app/lib/core/demo/hive_demo_data_store.dart` | Implements `DemoDataStore` over an injected Hive box; exposes read/keys/write/delete/clear. | Keep as demo-profile storage. Do not wrap in tenant cache API. |
| `packages/alhambra_data_prefs/lib/src/shared_prefs_key_value_store.dart` | Declares `SharedPrefsKeyValueStore implements KeyValueStore`. | Key/value adapter, not Cache. |
| `packages/alhambra_data_sembast/lib/src/sembast_key_value_store.dart` | Declares `SembastKeyValueStore implements KeyValueStore`. | Key/value adapter, not Cache. |
| `packages/alhambra_commerce_pos_storage/lib/src/pos_order_save_outbox_snapshot_store.dart` | Dedicated `POSOrderSaveOutboxSnapshotStore` read/write snapshot port. | Domain-specific outbox persistence, not Cache. Tenant isolation must be enforced by a host adapter/schema once trusted ownership is part of its contract. |
| `alhambra_app/lib/services/objectbox/object_cache_manager.dart` | ObjectBox queries are keyed by session ID and related transcript/attachment IDs; operations use entity boxes directly. | App-specific persistence, not generic Cache. Do not claim CacheNamespace would partition ObjectBox queries. |

The ObjectBox source requires a separate schema/repository audit before any tenant-aware migration: identify entity ownership fields, every query/write/delete path, bootstrap identity availability, existing persisted rows and migration/rollback. A wrapper around this manager would not itself add tenant predicates to ObjectBox queries.

## Migration decision

No existing inspected host persistence surface qualifies for a safe mechanical migration to `CacheNamespace` / `CacheKeyScope`. The generic cache contracts and their adapters are infrastructure, while the inspected application stores have distinct ownership and persistence semantics.

Do not:
- classify every class with “cache” in its name as implementing the generic Cache contract;
- wrap KeyValueStore or domain-specific stores in CacheNamespace without a new explicit contract;
- substitute project, session, user, device or demo-profile identifiers for a validated tenant ID;
- give feature code the parent namespace when it should receive only a CacheKeyScope;
- add a repository-wide lint banning unscoped cache calls until actual consumers and global caches are enumerated.

## Required next evidence for a complete call-site graph

1. Run source-level searches from a full checkout for imports of `package:alhambra_data/alhambra_data.dart` and direct cache symbols (`Cache`, `PartitionedCache`, `CacheNamespace`, `CacheKeyScope`, `MemoryCache`, `Sqlite3Cache`).
2. Resolve each import to concrete constructor injection, provider/DI registration, read/write/remove/clear call sites, background jobs and tests.
3. Classify each instance as global, device, demo-profile, principal, project, tenant or capability-owned; document the trusted identity source.
4. For ObjectBox and other dedicated stores, separately trace schema/entities and query predicates rather than treating them as generic caches.
5. Only migrate a real tenant-aware consumer after persisted-key/schema migration, rollback, tenant switch/sign-out, stale async work, failure and restart tests are specified.

## Validation

This is a documentation/source-inventory milestone. GitHub tree metadata and the named source files were inspected directly. No local Dart/Flutter formatting, analyzer or test run is claimed. The GitHub code-search index did not return results, so the remaining call-site graph gap is explicit rather than inferred away.
