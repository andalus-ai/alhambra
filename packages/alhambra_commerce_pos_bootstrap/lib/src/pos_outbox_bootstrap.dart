/// A trusted host scope. Values are stable opaque identifiers, never display
/// names or customer-provided strings.
final class POSOutboxBootstrapScope {
  POSOutboxBootstrapScope({
    required this.tenantId,
    required this.storeId,
  }) {
    if (tenantId.trim().isEmpty || storeId.trim().isEmpty) {
      throw ArgumentError('Tenant and store identifiers must not be empty.');
    }
  }

  final String tenantId;
  final String storeId;

  @override
  bool operator ==(Object other) =>
      other is POSOutboxBootstrapScope &&
      other.tenantId == tenantId &&
      other.storeId == storeId;

  @override
  int get hashCode => Object.hash(tenantId, storeId);
}

/// Durable bootstrap lifecycle. Transitions are intentionally monotonic.
enum POSOutboxBootstrapState {
  uninitialized,
  existing,
  unknown,
  reservedNew,
  keyCreatedPendingCommit,
  ready,
  recoveryRequired,
}

/// A durable journal snapshot. [revision] is used for compare-and-set fencing.
final class POSOutboxBootstrapJournal {
  POSOutboxBootstrapJournal({
    required this.scope,
    required this.storeUuid,
    required this.intentId,
    required this.revision,
    required this.state,
    this.keyId,
    this.keyVersion,
  }) {
    if (storeUuid.trim().isEmpty || intentId.trim().isEmpty || revision < 0) {
      throw ArgumentError('Invalid POS outbox bootstrap journal identity.');
    }
    if ((keyId == null) != (keyVersion == null) ||
        (keyVersion != null && keyVersion! <= 0)) {
      throw ArgumentError(
        'Key ID and positive key version must be supplied together.',
      );
    }
    if (keyId != null && keyId!.trim().isEmpty) {
      throw ArgumentError('Key ID must not be empty.');
    }
  }

  final POSOutboxBootstrapScope scope;
  final String storeUuid;
  final String intentId;
  final int revision;
  final POSOutboxBootstrapState state;
  final String? keyId;
  final int? keyVersion;

  @override
  bool operator ==(Object other) =>
      other is POSOutboxBootstrapJournal &&
      other.scope == scope &&
      other.storeUuid == storeUuid &&
      other.intentId == intentId &&
      other.revision == revision &&
      other.state == state &&
      other.keyId == keyId &&
      other.keyVersion == keyVersion;

  @override
  int get hashCode => Object.hash(
    scope,
    storeUuid,
    intentId,
    revision,
    state,
    keyId,
    keyVersion,
  );
}

/// Result of an authoritative atomic inspect-and-reserve operation.
sealed class POSOutboxBootstrapInspection {
  const POSOutboxBootstrapInspection();
}

/// Existing or ambiguous evidence must never authorize key creation.
final class POSOutboxBootstrapNotNew extends POSOutboxBootstrapInspection {
  const POSOutboxBootstrapNotNew(this.state);
  final POSOutboxBootstrapState state;
}

/// Only a backend-created reservation may carry a new-store authorization.
final class POSOutboxBootstrapReserved extends POSOutboxBootstrapInspection {
  POSOutboxBootstrapReserved({
    required this.journal,
    required this.authorization,
    required this.evidence,
  }) {
    if (classifyPOSOutboxBootstrapEvidence(evidence) !=
        POSOutboxBootstrapEvidenceClassification.newStore) {
      throw ArgumentError(
        'A POS new-store reservation requires complete atomic all-absent evidence.',
      );
    }
    if (authorization.scope != journal.scope ||
        authorization.storeUuid != journal.storeUuid ||
        authorization.intentId != journal.intentId) {
      throw ArgumentError(
        'POS bootstrap authorization must match the reserved journal identity.',
      );
    }
    if (journal.state != POSOutboxBootstrapState.reservedNew) {
      throw ArgumentError(
        'A POS new-store reservation must carry a reservedNew journal.',
      );
    }
  }

  final POSOutboxBootstrapJournal journal;
  final POSOutboxNewStoreAuthorization authorization;

  /// Complete evidence inventory captured under the backend's atomic boundary.
  ///
  /// The classifier verifies completeness and the host's atomicity attestation.
  /// It cannot independently prove that the backend actually enforced a lock
  /// or serializable transaction; that implementation still requires audit.
  final POSOutboxBootstrapEvidenceInventory evidence;
}

/// Host-issued, exact-intent, single-use capability.
///
/// Implementations MUST atomically consume this capability, reject replay,
/// expiry and scope/intent mismatch, and persist consumption durably. Callers
/// must not serialize or reconstruct an authorization.
abstract interface class POSOutboxNewStoreAuthorization {
  POSOutboxBootstrapScope get scope;
  String get storeUuid;
  String get intentId;
  Future<bool> consume({
    required POSOutboxBootstrapScope scope,
    required String storeUuid,
    required String intentId,
  });
}

/// Durable journal port. Initial creation uses expectedRevision -1 and writes
/// revision 0. Every subsequent successful update increments revision by one.
abstract interface class POSOutboxBootstrapJournalStore {
  Future<POSOutboxBootstrapJournal?> readJournal(
    POSOutboxBootstrapScope trustedScope,
  );

  Future<POSOutboxBootstrapJournal> compareAndSetJournal({
    required POSOutboxBootstrapJournal next,
    required int expectedRevision,
  });
}

/// Atomic host persistence boundary for full bootstrap coordination.
///
/// [inspectAndReserveNewStore] MUST inspect database, manifest, journal,
/// legacy data and restore evidence under one exclusive lock/transaction.
/// It may return [POSOutboxBootstrapReserved] only after durably reserving a
/// random store UUID and pending intent. Null reads, missing files, permission
/// errors, I/O failures and inconclusive checks MUST return
/// [POSOutboxBootstrapNotNew] with state [POSOutboxBootstrapState.unknown] or
/// throw; they are never proof of a new store.
///
/// Implementations must also implement [POSOutboxBootstrapJournalStore].
abstract interface class POSOutboxBootstrapBackend
    implements POSOutboxBootstrapJournalStore {
  Future<POSOutboxBootstrapInspection> inspectAndReserveNewStore({
    required POSOutboxBootstrapScope trustedScope,
    required String intentId,
  });
}

/// Returns whether a requested transition is allowed by the lifecycle model.
///
/// Backends must additionally enforce scope, intent, store UUID and revision
/// equality; this helper is not a substitute for transactional CAS.
bool canTransitionPOSOutboxBootstrap({
  required POSOutboxBootstrapState from,
  required POSOutboxBootstrapState to,
}) {
  if (from == to) return false;
  if (to == POSOutboxBootstrapState.recoveryRequired) {
    return from != POSOutboxBootstrapState.uninitialized;
  }
  return switch (from) {
    POSOutboxBootstrapState.uninitialized =>
      to == POSOutboxBootstrapState.existing ||
          to == POSOutboxBootstrapState.unknown ||
          to == POSOutboxBootstrapState.reservedNew,
    POSOutboxBootstrapState.reservedNew =>
      to == POSOutboxBootstrapState.keyCreatedPendingCommit,
    POSOutboxBootstrapState.keyCreatedPendingCommit =>
      to == POSOutboxBootstrapState.ready,
    POSOutboxBootstrapState.existing ||
    POSOutboxBootstrapState.unknown ||
    POSOutboxBootstrapState.ready ||
    POSOutboxBootstrapState.recoveryRequired => false,
  };
}
