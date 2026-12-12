# Commerce POS host-owned outbox persistence M14

## Decision

M14 removes the undeclared `package:kaysir` LocalDB implementation from the
POS module's outbox repository. The module now exposes a narrow
`POSOrderSaveOutboxSnapshotStore` port and a Riverpod composition point,
`posOrderSaveOutboxSnapshotStoreProvider`.

The host owns the concrete database, encryption, secure-key lookup, backup,
durability and migration behavior. The POS repository owns snapshot encoding,
decoding and corruption detection only.

## Runtime behavior

- The default snapshot-store provider throws a descriptive `StateError`.
  This is intentional fail-closed behavior: an unconfigured host must not
  silently use an in-memory store and lose queued offline sales on process exit.
- Production hosts must override the provider with a durable implementation
  before outbox hydration or mutation.
- `MemoryPOSOrderSaveOutboxSnapshotStore` remains available for tests and
  explicitly transient sessions; it is not a production offline-sales store.
- The legacy encryption-key provider remains as an explicit migration
  compatibility contract for host adapters. Its Riverpod provider now fails
  closed until the host supplies a resolver; the POS module never selects the
  historical hard-coded key by default and never initializes LocalDB itself.
- Existing LocalDB databases are not opened, re-keyed, rewritten or cleared by
  this change. A host adapter must preserve the existing storage key and
  encryption behavior until the separate migration gate in M13 is satisfied.

## Host adapter requirements

A durable adapter must:
1. Preserve the existing outbox snapshot key and serialized schema unless a
   separately reviewed migration is implemented.
2. Return `null` only when no snapshot exists; malformed values must surface
   as errors rather than being treated as an empty outbox.
3. Keep the last known-good snapshot when a write fails.
4. Document its actual durability/atomicity guarantees; the POS module makes
   no stronger promise.
5. Use host-managed secret storage where encryption is required and never
   treat a missing secret as proof of a new database.
6. Provide restart, corruption, interrupted-write and restore tests against
   the real persistence engine.

## Scope and remaining work

This is a storage ownership seam, not a complete standalone POS package.
The broader `modules/commerce/point_of_sales/` tree remains a legacy module
with no package manifest and extensive application-level composition. Its
full package extraction requires a separate dependency/import/route/provider
inventory and should be delivered vertical slice by vertical slice.

The previous LocalDB implementation cannot be retained as a compiling module
adapter because its `kaysir` dependency and source are absent from this
repository's declared package graph. The owning application must supply that
adapter when its real dependency contract is available.

## Validation

- Added host-provider tests to the standalone Flutter host test suite.
- Repository tests cover fail-closed default composition and host-injected
  snapshot round-tripping.
- Dart format, analyzer and Flutter tests are reported separately in the PR
  checks; no database migration or production LocalDB integration is claimed.
