# Recovery Audit Cross-Store Snapshots

PluginRecoveryAuditSnapshot records the observation boundary for provenance,
external anchor, and signing-key lifecycle histories. It includes a stable
snapshot ID, chain ID, capture/expiry times, consistency level, and each
store's sequence watermark and head identity.

## Consistency levels

- sequentialWatermarks: the reference reader reads the three stores in turn.
  This detects later changes but is not an atomic snapshot.
- coordinatedWatermarks: a host provider coordinates store-specific watermarks
  under its own documented protocol.
- atomic: a host provider guarantees a common atomic read boundary, typically
  through a host-owned transaction or snapshot facility.

Alhambra does not implement distributed transactions or locks. Providers must
report only guarantees they actually enforce. A consistency label is metadata,
not a mechanism.

## Capture and validation

PluginRecoveryAuditSnapshotReader is a read-only sequential reference provider.
Hosts can implement PluginRecoveryAuditSnapshotProvider with database-native
transactions or another coordinated snapshot facility.

Before generating or exporting an audit report against a captured view, hosts
can call PluginRecoveryAuditSnapshotValidator. It checks expiry, minimum
consistency, and whether any store advanced or its captured head was rewritten.
A changed store causes validation to fail; hosts should capture a new snapshot
and regenerate the report rather than silently mixing views.

The validator is a freshness check, not a lock. A store can change immediately
after validation. Hosts requiring a guaranteed atomic report must generate it
within their own snapshot/transaction boundary. Snapshot IDs and watermarks
are not authorization tokens; hosts must bind them to tenant, principal, and
query scope.

## Boundaries

- Capture is read-only and does not repair or mutate histories.
- The reference reader validates contiguous ordering, but does not verify
  provenance event digests or anchor signatures.
- Existing audit verifiers remain responsible for integrity/signature checks.
- Durable stores must independently prevent deletion, truncation, and rollback.
- Existing audit reporter callers remain unchanged; this is an optional host
  orchestration contract.
