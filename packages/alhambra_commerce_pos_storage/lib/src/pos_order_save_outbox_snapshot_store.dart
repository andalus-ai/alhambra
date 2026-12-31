/// Host-owned persistence port for a single serialized POS outbox snapshot.
///
/// Implementations must preserve the last successfully written snapshot when
/// a write fails. The contract does not itself promise atomicity, encryption,
/// transaction semantics, cross-process locking or durability; concrete
/// adapters must document and test their guarantees.
abstract class POSOrderSaveOutboxSnapshotStore {
  Future<Map<String, Object?>?> read();

  Future<void> write(Map<String, Object?> snapshot);
}

/// Explicit storage-presence contract for hosts that can distinguish a
/// genuinely absent snapshot from an unavailable or inconclusive read.
///
/// This is deliberately separate from [POSOrderSaveOutboxSnapshotStore] so
/// existing adapters remain source-compatible. Bootstrap code must treat
/// [POSOrderSaveOutboxSnapshotUnknown] as inconclusive, never as absence.
abstract interface class POSOrderSaveOutboxSnapshotPresenceStore
    implements POSOrderSaveOutboxSnapshotStore {
  Future<POSOrderSaveOutboxSnapshotReadResult> inspectSnapshot();
}

/// Result of an authoritative snapshot-presence inspection.
sealed class POSOrderSaveOutboxSnapshotReadResult {
  const POSOrderSaveOutboxSnapshotReadResult();
}

/// The host positively established that no outbox snapshot exists.
final class POSOrderSaveOutboxSnapshotAbsent
    extends POSOrderSaveOutboxSnapshotReadResult {
  const POSOrderSaveOutboxSnapshotAbsent();
}

/// A snapshot exists. An empty map is still positive evidence of presence.
final class POSOrderSaveOutboxSnapshotPresent
    extends POSOrderSaveOutboxSnapshotReadResult {
  POSOrderSaveOutboxSnapshotPresent(Map<String, Object?> snapshot)
      : snapshot = Map<String, Object?>.unmodifiable(snapshot);

  final Map<String, Object?> snapshot;
}

/// The host cannot establish presence or absence. This includes unsupported
/// inspection, permission denial, unavailable storage and inconclusive reads.
final class POSOrderSaveOutboxSnapshotUnknown
    extends POSOrderSaveOutboxSnapshotReadResult {
  const POSOrderSaveOutboxSnapshotUnknown();
}
