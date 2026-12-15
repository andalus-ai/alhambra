/// Host-owned persistence port for a single serialized POS outbox snapshot.
///
/// Implementations must preserve the last successfully written snapshot when
/// a write fails. The contract does not itself promise atomicity, encryption,
/// transaction semantics, cross-process locking or durability; concrete
/// adapters must document and test their guarantees.
abstract interface class POSOrderSaveOutboxSnapshotStore {
  Future<Map<String, Object?>?> read();

  Future<void> write(Map<String, Object?> snapshot);
}
