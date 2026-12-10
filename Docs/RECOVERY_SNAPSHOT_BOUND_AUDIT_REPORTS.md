# Snapshot-Bound Recovery Audit Reports

The existing PluginRecoveryProvenanceAuditReporter remains available unchanged.
Hosts that need a report tied to a previously captured cross-store view can use
PluginRecoverySnapshotBoundAuditReporter.

## Generation flow

1. The host captures a PluginRecoveryAuditSnapshot using its selected provider.
2. The bound reporter validates the snapshot before report generation.
3. It invokes the existing provenance audit reporter.
4. It validates the same snapshot again after report generation.
5. It returns PluginRecoveryBoundAuditReport only if both validations pass.

A stale, expired, or insufficiently consistent snapshot raises
PluginRecoveryAuditSnapshotRejected with the validation disposition. The
existing reporter API and codec remain backward-compatible.

## Export envelope

PluginRecoveryBoundAuditReportCodec emits a versioned JSON envelope containing:
- the full snapshot identity and expiry;
- consistency level;
- provenance, anchor, and key-history watermarks/head identities;
- the existing audit report payload.

This makes the report's observation boundary explicit to downstream storage,
review, and export systems. The codec does not sign or authenticate the report;
hosts should use their established signing, access-control, and retention
mechanisms when reports are evidence artifacts.

## Important consistency boundary

Validation before and after generation is a freshness guard, not a lock.
A store may change immediately after the final validation. A sequential or
coordinated watermark provider does not become atomic because a report is
bound to it.

For a strict atomic report, the host must generate the report and read all
underlying histories within the same host-owned transaction/snapshot boundary.
The host should provide a snapshot provider that reflects that boundary and
must not publish the report outside its validity window. Alhambra does not
provide distributed transactions or cross-store locks.

The bound report constructor also checks that chain IDs and provenance
sequences match, and that report generation time falls inside the snapshot
lifetime. This is a consistency check, not a cryptographic proof.
