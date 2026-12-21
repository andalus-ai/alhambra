/// Evidence inventory policy for fail-closed POS store bootstrap.
enum POSOutboxBootstrapEvidenceKind {
  database,
  outboxRecords,
  manifest,
  bootstrapJournal,
  legacyPersistence,
  schemaMarkers,
  restoredBackupProvenance,
  priorStoreOrKeyMetadata,
}

/// The result of checking one authoritative evidence source.
enum POSOutboxBootstrapEvidenceStatus {
  present,
  absent,
  unknown,
}

/// Aggregate result. Only [newStore] may be used as an input to a separate,
/// host-owned atomic reservation operation.
enum POSOutboxBootstrapEvidenceClassification {
  existingStore,
  newStore,
  unknown,
}

/// One observation from a trusted host evidence reader.
final class POSOutboxBootstrapEvidenceObservation {
  const POSOutboxBootstrapEvidenceObservation({
    required this.kind,
    required this.status,
  });

  final POSOutboxBootstrapEvidenceKind kind;
  final POSOutboxBootstrapEvidenceStatus status;
}

/// Complete evidence inventory captured by the host.
///
/// [inspectionWasAtomic] is an attestation by the host coordinator that all
/// listed sources were inspected under one exclusive lock or equivalent
/// serializable transaction. This value cannot prove that implementation;
/// it must only be true after the host's concurrency contract is independently
/// verified.
final class POSOutboxBootstrapEvidenceInventory {
  POSOutboxBootstrapEvidenceInventory({
    required Iterable<POSOutboxBootstrapEvidenceObservation> observations,
    required this.inspectionWasAtomic,
  }) : observations = List.unmodifiable(observations) {
    final seen = <POSOutboxBootstrapEvidenceKind>{};
    for (final observation in this.observations) {
      if (!seen.add(observation.kind)) {
        throw ArgumentError('Duplicate POS bootstrap evidence kind.');
      }
    }
  }

  final List<POSOutboxBootstrapEvidenceObservation> observations;
  final bool inspectionWasAtomic;
}

/// Deterministic policy. Missing, unknown or non-atomic evidence never means
/// that a store is new.
POSOutboxBootstrapEvidenceClassification classifyPOSOutboxBootstrapEvidence(
  POSOutboxBootstrapEvidenceInventory inventory,
) {
  if (inventory.observations.any(
    (item) => item.status == POSOutboxBootstrapEvidenceStatus.present,
  )) {
    return POSOutboxBootstrapEvidenceClassification.existingStore;
  }

  if (!inventory.inspectionWasAtomic) {
    return POSOutboxBootstrapEvidenceClassification.unknown;
  }

  final byKind = {
    for (final observation in inventory.observations)
      observation.kind: observation.status,
  };

  if (byKind.length != POSOutboxBootstrapEvidenceKind.values.length) {
    return POSOutboxBootstrapEvidenceClassification.unknown;
  }

  for (final kind in POSOutboxBootstrapEvidenceKind.values) {
    if (byKind[kind] != POSOutboxBootstrapEvidenceStatus.absent) {
      return POSOutboxBootstrapEvidenceClassification.unknown;
    }
  }

  return POSOutboxBootstrapEvidenceClassification.newStore;
}
