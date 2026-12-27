# alhambra_data

Pure-Dart storage and offline-data contracts for Alhambra.

## Ownership

The package defines shared contracts for key-value, local and secure stores,
databases/transactions, caches, connectivity, repositories, offline queues,
sync/conflict handling and file transfer/storage. It depends on
`alhambra_core` and `meta`, with no Flutter SDK dependency in its manifest.

It does not choose a concrete database, guarantee durability for every
implementation, own encryption/key management, or define capability-specific
data schemas. Capabilities own their domain data and depend on these ports;
storage engines and platform integrations remain optional adapters.

## Adapter selection

| Adapter | Role | Important boundary |
|---|---|---|
| [alhambra_data_sqlite](../alhambra_data_sqlite/README.md) | Pure-Dart `sqlite3` implementation for Database, OfflineQueue, LocalStore and LocalRecordStore. | Not evidence of Android/iOS/Web plugin support. Single connection serialization is not cross-process locking. |
| [alhambra_data_secure](../alhambra_data_secure/README.md) | Flutter `flutter_secure_storage` implementation of SecureStore. | Host supplies platform options, backup rules, entitlements, recovery and upgrade policy. |
| [alhambra_identity_sqlite](../alhambra_identity_sqlite/README.md) | Identity-specific SQLite persistence. | Capability adapter, not a general-purpose data engine. |

Do not add Flutter or vertical capability dependencies to this package to
support one platform or product. A mobile/Web implementation must be a
separate adapter implementing the existing contracts with platform-specific
build, lifecycle, restart, migration and durability evidence.

## Tenant-scoped local records

`LocalRecord.organizationId` is part of record identity. The in-memory store
uses a structured composite key; the SQLite adapter uses a tagged, reversible
encoding so a tenant ID cannot alias the context-free scope or delimiter
characters in another key segment.

Use `get`, `listForOrg`, `purge` and
`pendingSyncRecordsForOrg(organizationId)` with the active organization for
tenant-facing work. The legacy `pendingSyncRecords` getter intentionally
returns pending records from every scope and is reserved for a trusted global
coordinator. It must not be used directly as a tenant-facing data source.

The SQLite adapter migrates existing untagged organization keys transactionally.
Legacy `_` values are interpreted as context-free because that is how the
previous reader decoded them. A historical tenant whose ID was literally `_`
cannot be distinguished from a context-free record after the fact; the old
representation had already collapsed those identities. New writes support
that tenant ID without collision.

These are local partitioning guarantees, not authorization. The server must
continue to authenticate and authorize every operation. Tenant changes should
also cancel/drain tenant-bound work and clear tenant-specific in-memory view
state as appropriate; do not call a global cache `clear()` when only one
tenant is being switched.


## Cache namespaces

The base `Cache` contract remains intentionally small and backward-compatible:
its `clear()` method clears the entire cache. Do not use it to implement a
tenant switch or tenant logout when the cache may contain entries belonging
to other tenants.

For independently invalidatable partitions, use the optional
`PartitionedCache` capability and compose a `CacheNamespace` view:

```dart
final cache = MemoryCache();
final tenantCache = CacheNamespace(
  cache: cache,
  namespace: 'tenant:<stable-organization-id>',
);

await tenantCache.put('profile', profile);
final cachedProfile = await tenantCache.get<Profile>('profile');

// Clears only this namespace; other tenants and global keys remain.
await tenantCache.clear();
```

Namespace identifiers must be stable and unique within the backing cache.
Avoid secrets or access tokens in namespace names. The namespace API separates
global string keys from namespaced keys and isolates each namespace from every
other namespace. `CacheNamespace.clear()` delegates to
`PartitionedCache.clearNamespace`; it never falls back to global `Cache.clear`.

Adapters that only implement `Cache` remain compatible but cannot be wrapped
in `CacheNamespace`. A persistent or remote adapter must implement
`PartitionedCache` with durable, atomic namespace filtering/invalidation
before it can safely support tenant-scoped cache lifecycle. Do not simulate
that capability with a process-local key registry: it loses invalidation
metadata on restart and can leave stale tenant data behind.

`MemoryCache` implements `PartitionedCache` for in-process use and tests.
The current `alhambra_data_sqlite` adapter does not implement a cache
contract; no persistent SQLite cache semantics are implied by this API.
These namespaces are local data partitioning, not authorization or encryption.

## Verification

Package tests:
- `test/alhambra_data_test.dart`
- `test/alhambra_data_p12_test.dart`
- `test/local_record_tenant_scope_test.dart`

Run `dart format --output=none --set-exit-if-changed .`,
`dart analyze` and `dart test` from this directory. A contract test or
in-memory fake does not prove crash durability, encryption at rest, or native
platform behavior.


## Tenant-aware offline synchronization

`SyncOperation.organizationId` is the ownership scope for a queued mutation.
`DefaultSyncEngine` dispatches a tenant-owned operation only when the supplied
`SyncContext.organizationId` is present and matches that operation. If the
caller omits the context, or supplies a context without an organization, the
engine skips tenant-owned operations and leaves them queued for a later run
under their owning tenant. A mismatched tenant is also skipped.

An operation with `organizationId == null` is explicitly context-free and may
still dispatch without a tenant context. Use that only for genuinely global
operations; every tenant-owned mutation must persist its organization ID when
it is enqueued. Missing ownership metadata must not be used as a shortcut to
make tenant work dispatchable.

This is a local dispatch guard, not authorization. The backend must validate
the tenant-bound credential and authorize every mutation independently. A
`SyncContext` is a snapshot for one sync invocation; hosts must prevent or
cancel/drain overlapping sync runs during tenant changes, and tenant-protected
dispatchers should additionally compose the Numou request lifecycle guard when
using Numou.

## Cache ownership inside a tenant (M21)
## Consumer adoption status (M22)

The generic cache contracts are opt-in. The current host stores reviewed for M22 are dedicated demo-profile storage, generic key/value adapters, a POS outbox snapshot port and application-local ObjectBox persistence; they are not interchangeable implementations of `Cache`. Do not wrap them in tenant namespaces merely because they persist data. A tenant-aware consumer must be migrated at its actual owner with trusted tenant identity, complete call-site tracing, persisted-data migration and cross-tenant lifecycle tests. See the [M22 consumer audit](../../Docs/architecture/CACHE_OWNERSHIP_CONSUMER_AUDIT_M22.md) for the inspected surfaces and adoption criteria.


A tenant namespace is the invalidation boundary, not the key-ownership
boundary. When several capabilities share that tenant namespace, give each
capability a stable CacheKeyScope rather than inventing ad-hoc string
prefixes:

```dart
final tenantCache = CacheNamespace(
  cache: partitionedCache,
  namespace: trustedTenantId,
);
final catalogCache = CacheKeyScope(
  cache: tenantCache,
  scope: 'commerce.catalog',
);
final crmCache = CacheKeyScope(
  cache: tenantCache,
  scope: 'crm.contacts',
);

await catalogCache.put('item:42', catalogItem);
await crmCache.put('contact:42', crmContact);

// Tenant lifecycle clears the enclosing tenant namespace once.
await tenantCache.clear();
```

CacheKeyScope exposes only get/put/remove, intentionally no clear().
Feature-level code therefore cannot accidentally clear another feature's
entries or the whole tenant partition. Use stable, non-secret owner IDs; nested
scopes are supported. The scope/key encoding is deterministic and
delimiter-safe. The @alhambra-scope: prefix is reserved: do not write raw
keys with that prefix into the same backing cache view.

Ownership rules:

- Global, user/device and tenant data must use distinct explicit ownership
  boundaries; do not put tenant-owned values in the unscoped global cache.
- Within a tenant namespace, every capability must use a unique stable owner
  scope. Do not share an owner scope between unrelated modules.
- Only the tenant lifecycle/composition root should retain the
  CacheNamespace and call its clear(); feature services receive their
  CacheKeyScope view.
- A cache namespace or key scope is local partitioning, not authorization,
  encryption, membership proof or a substitute for server-side checks.
- A cache API cannot prove that every caller chose the correct scope. Enforce
  ownership through dependency injection and code review; do not treat the
  helper as a security boundary.