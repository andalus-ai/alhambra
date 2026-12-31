# Generic cache consumer full source trace M26

## Scope and method

M26 reviewed every one of the 64 candidate paths emitted by the M24 CI artifact, not just the 53 files importing `package:alhambra_data/alhambra_data.dart`. Each candidate was fetched from the repository and inspected for imports, concrete declarations, implemented interfaces, query/storage operations and lexical `.clear()` matches. The M24 artifact was downloaded and its JSON/Markdown report checked directly.

The inventory is a lexical candidate census, not a compiler-backed call graph. GitHub's code-search index did not return usable matches for the relevant symbols, so this milestone relies on the complete M24 artifact candidate list and direct source inspection of all 64 listed files. It does not claim an exhaustive import graph over all 6,177 Dart files or runtime reachability through dynamic/conditional composition.

## M24 scanner evidence

| Measure | Result |
|---|---:|
| Authored Dart files scanned | 6,177 |
| Candidate files | 64 |
| Public `alhambra_data` import files | 53 |
| Generic cache symbol occurrences | 80 |
| Possible `.clear()` calls | 19 |
| Scanner read errors | 0 |

The 19 possible `.clear()` matches are lexical receiver-agnostic matches. They include queue, key-value, secure-token, local-store and test cleanup operations; they are not 19 confirmed generic Cache clears.

## Candidate disposition by owner

| Owner | Files | Source-level disposition |
|---|---:|---|
| `.github` integration tests | 2 | File-store integration and Sqflite database/preference interrupted-write tests. No generic Cache instance. |
| `alhambra_app` | 5 | Four false-positive UI/description occurrences of “Cache” (backend monitor “Paged KV Cache”, dashboard metric label); one POS secure-store key-provider test. No generic Cache consumer. |
| `examples` | 2 | Plugin navigation preference adapter and test use `KeyValueStore` / `InMemoryKeyValueStore`, not Cache. |
| Legacy commerce | 1 | POS outbox encryption-key provider uses `SecureStore`; not Cache. |
| Legacy finance | 4 | Cash and billing SQLite migration/unit-of-work/invoice issuance use `Database` and `DatabaseTransaction`; not Cache. |
| Legacy gallery | 1 | “Cache” tab and thumbnail-cache UI text; no `alhambra_data` import or Cache API. |
| `alhambra_data` | 10 | Canonical Cache contracts/MemoryCache/namespace/scope implementations plus their tests; these are API implementation and contract tests, not downstream feature consumers. |
| `alhambra_data_file_local` | 2 | `LocalFileStore implements FileStore` and tests; not Cache. |
| `alhambra_data_prefs` | 2 | `SharedPrefsKeyValueStore implements KeyValueStore` and tests; not Cache. |
| `alhambra_data_secure` | 2 | `FlutterSecureStoreAdapter implements SecureStore` and tests; not Cache. |
| `alhambra_data_sembast` | 5 | Sembast KeyValueStore, LocalRecordStore, LocalStore and OfflineQueue adapters plus tests; none implements Cache. |
| `alhambra_data_sqflite` | 2 | Sqflite implementation of the shared Database/DatabaseTransaction contracts and tests; not Cache. |
| `alhambra_data_sqlite` | 8 | `Sqlite3Cache implements PartitionedCache` plus its tests; the other candidates are Database, LocalStore, LocalRecordStore and OfflineQueue implementations/tests. |
| `alhambra_identity_oauth` | 3 | OAuth token provider and secure token store use SecureStore; `.clear()` is credential cleanup, not Cache clearing. |
| `alhambra_identity_sqlite` | 1 | SQLite identity, membership, role and audit persistence uses Database; not Cache. |
| `alhambra_network_connectivity` | 2 | Connectivity monitor implementation/test; shared data import does not represent Cache use. |
| `alhambra_network_dio` | 1 | “Cache” is the HTTP `Cache-Control: no-cache` header; no `alhambra_data` import or Cache contract. |
| `alhambra_numou` | 5 | Secure tenant context store plus tenant cache lifecycle adapter and tests. This is the only downstream production implementation in the candidate set that explicitly consumes the generic cache partition capability. |
| `alhambra_plugin_host` | 1 | Dashboard preference persistence uses Database; not Cache. |
| `alhambra_supply_chain_inventory_sqlite` | 5 | Inventory lifecycle, receiving, reservation, fulfillment and stock-movement transaction stores use Database/DatabaseTransaction; not Cache. |
| **Total** | **64** | |

## Concrete generic-cache surface

### Canonical contract and namespace implementations

- `packages/alhambra_data/lib/src/cache/cache.dart`: neutral `Cache` contract.
- `packages/alhambra_data/lib/src/cache/partitioned_cache.dart`: optional `PartitionedCache` capability.
- `packages/alhambra_data/lib/src/cache/cache_namespace.dart`: `CacheNamespace implements Cache`, delegates scoped reads/writes/removes/clear to `PartitionedCache`.
- `packages/alhambra_data/lib/src/cache/cache_key_scope.dart`: non-invalidating capability-owned key view.
- `packages/alhambra_data/lib/src/cache/memory_cache.dart`: `MemoryCache implements PartitionedCache`.
- `packages/alhambra_data_sqlite/lib/src/sqlite3_cache.dart`: `Sqlite3Cache implements PartitionedCache`, with explicit value codec and namespace storage.

The MemoryCache, CacheNamespace, CacheKeyScope and Sqlite3Cache candidate references are concentrated in package-owned tests. No downstream app/feature composition root registering a production `MemoryCache` or `Sqlite3Cache` was identified in the 64 candidate source files. This is a bounded source finding, not proof that no dynamic or unindexed registration exists elsewhere.

### Actual downstream cache integration

`packages/alhambra_numou/lib/src/tenancy/numou_tenant_cache_lifecycle.dart` is a concrete downstream adapter. It accepts `PartitionedCache` and calls `clearNamespace(tenantId)`. The Numou tenant context manager invokes its callback during tenant switch/clear; the related tests verify the previous tenant is invalidated while global and other-tenant entries remain.

This adapter is a lifecycle bridge, not a feature cache consumer: it does not read/write feature data or choose capability keys. No production capability in the candidate set currently demonstrates adoption of `CacheNamespace` plus `CacheKeyScope` for its own cached data.

## Confirmed false positives and non-cache contracts

- UI strings mentioning cache, including “Paged KV Cache” and inference “Cache” metric labels, do not reference the generic cache contract.
- Gallery cache controls concern a thumbnail-cache feature/bridge and are not backed by `alhambra_data.Cache` in the inspected source.
- `Cache-Control` in the SSE client is an HTTP header.
- `Database`, `DatabaseTransaction`, `KeyValueStore`, `SecureStore`, `FileStore`, `LocalStore`, `LocalRecordStore`, `OfflineQueue` and `ConnectivityMonitor` are separate contracts with different ownership/lifecycle semantics. Their `.clear()` methods must not be interpreted as generic cache invalidation.
- Finance and supply-chain SQLite implementations are transactional domain persistence, not cache layers. Replacing them with a cache namespace would be a category error.
- POS outbox encryption-key storage is credential/key management, not a cache.

## Ownership and migration decision

**No feature consumer is approved for a generic-cache migration in M26.** The only explicit downstream cache-specific production adapter is Numou tenant invalidation. The generic cache implementation itself is exercised primarily by its owning package tests in the reviewed candidate set.

Do not:
- migrate Database, LocalRecordStore, OfflineQueue, KeyValueStore, SecureStore, FileStore or domain transaction stores to CacheNamespace;
- add tenant IDs to these unrelated contracts merely because they appeared in the lexical report;
- infer that a generic cache is currently used by a feature because a package imports the umbrella `alhambra_data.dart`;
- add a broad lint requiring every imported package to use CacheNamespace;
- use a global `.clear()` match as evidence of tenant leakage without resolving its receiver type.

A real feature cache adoption should be introduced only with an explicit cache owner, trusted tenant identity, host composition, a concrete PartitionedCache implementation, capability CacheKeyScope, invalidation lifecycle wiring and tests for tenant switch/sign-out/stale request/restart/failure.

## Remaining evidence gaps

1. The lexical scanner does not parse Dart AST, resolve aliases/types, or trace constructor injection, Riverpod/provider registrations, generated code, conditional imports, reflection or runtime reachability.
2. GitHub code search did not provide a usable independent cross-check. Direct review covered every M24 candidate file, but not every potential import/use site in all 6,177 files.
3. The ObjectBox app persistence path is separately covered by M25 and remains outside generic Cache. It still lacks trusted tenant/principal ownership fields and tenant-scoped queries.
4. The M24 Package Architecture Guardrails job's cache scanner tests passed and its artifact uploaded; the overall job failed in the separate package-dependency baseline audit. Do not attribute that dependency audit failure to cache implementation or use the scanner result as evidence that the whole workflow passed.

## Next step

The cache-consumer audit is now complete enough to close the proposed mechanical migration/lint track. The next useful work is not more cache abstraction: it is to select a real feature that needs caching, define its data freshness/eviction and ownership requirements, and integrate the existing neutral cache contracts at that feature's composition root. Keep this as a separate capability adoption, not a forced migration of unrelated persistence.
