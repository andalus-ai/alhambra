# Commerce POS storage presence contract M36

## Decision

M36 adds an additive storage-presence contract to
`alhambra_commerce_pos_storage`. Existing snapshot-store adapters remain
source-compatible. Hosts that can authoritatively distinguish absence from
presence may additionally implement `POSOrderSaveOutboxSnapshotPresenceStore`.

The result has three explicit states:

- `POSOrderSaveOutboxSnapshotAbsent`: the host established that no snapshot
  exists.
- `POSOrderSaveOutboxSnapshotPresent`: a snapshot exists; an empty snapshot
  is still positive evidence.
- `POSOrderSaveOutboxSnapshotUnknown`: presence cannot be established.

The POS repository exposes `inspectSnapshotPresence()`. Legacy adapters that
implement only the original read/write port return `Unknown` from this new
inspection method. The existing `load()` behavior remains unchanged for
backward compatibility; a null legacy read can still map to an empty domain
outbox for ordinary repository hydration.

## Why this change

The old nullable `read()` result cannot distinguish an absent snapshot from
an adapter that cannot explain why it returned null. Treating null as
authoritative absence is unsafe for bootstrap and recovery decisions. The new
inspection port prevents that inference without breaking existing adapters.

## Explicit limits

This is a storage-level observation only, not proof that a POS store is new.
A complete bootstrap still requires atomic inspection of database identity,
outbox, manifest, bootstrap journal, legacy persistence, schema markers,
backup/restore provenance and prior store/key metadata. The M34 classifier
and M35 reservation gate remain the governing policy.

The new interface does not create a lock, transaction, cross-process
coordination, encryption, crash durability, backup consistency or migration
capability. A host must not report `Absent` unless its implementation can
authoritatively establish absence; permission failures, unavailable storage,
corrupt metadata and I/O failures are `Unknown` or errors.

No concrete LocalDB integration is possible from the checked-in repository:
the M13 audit records that the dependency implementation, source and version
are not present in the host package graph. No guessed LocalDB API is added.

## Compatibility

- Existing `POSOrderSaveOutboxSnapshotStore` implementations remain valid.
- Existing `read()` and `write()` signatures are unchanged.
- Legacy adapters are conservatively classified as `Unknown` by the new
  inspection API.
- Existing repository `load()` semantics are unchanged.
- No persisted snapshot schema or journal format changes.

## Tests and validation

Pure contract tests cover absent versus present-empty, immutable snapshot
capture, and the explicit unknown result. Dart/Flutter tooling was not
available in the editing environment; tests, formatter, analyzer and
dependency resolution were not run.

## Next gate

M37 should obtain the actual host LocalDB source/version and supported
lifecycle/locking API, then implement a concrete presence inspector only if
its absence semantics are authoritative. Do not use this port alone to
authorize new-store bootstrap or enable key provisioning.
