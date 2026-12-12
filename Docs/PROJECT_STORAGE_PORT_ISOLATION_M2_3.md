# Project storage port isolation — M2.3

## Changes

- Removed direct `package:kaysir` imports from Project Management snapshot
  repositories. These application-specific adapters do not belong in a
  reusable feature package.
- Added `ProjectSnapshotStore` and a callback adapter for host-owned storage.
- Added required tenant, workspace and principal scope, normalized at
  construction time and propagated to every storage callback.
- Preserved repository serialization and snapshot shapes. No stored project
  records were migrated or rewritten.
- Declared Riverpod, fl_chart and intl in the legacy `ky_project` manifest,
  matching imports found in its Dart sources.

## Security and ownership

The scope is a storage partition, not an authorization decision. The host must
authenticate and authorize the principal before invoking the adapter. Host
storage implementations remain responsible for encryption, durability,
concurrency and transaction semantics. Never trust tenant or principal scope
supplied directly by untrusted UI input.

## Compatibility

The application-specific LocalDB adapter classes were removed from this
reusable package. Snapshot repository contracts and memory implementations
remain. Applications that used the removed adapters must supply a host
implementation through `CallbackProjectSnapshotStore`.

## Validation

Tests cover mandatory scope fields, normalization, callback partition
propagation, immutable snapshot writes and round-tripping. The package
architecture guard should be rerun to verify removal of downstream Kaysir
imports. Flutter analysis and tests remain CI-owned.
