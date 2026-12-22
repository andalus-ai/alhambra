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

## Verification

Package tests:
- `test/alhambra_data_test.dart`
- `test/alhambra_data_p12_test.dart`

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
