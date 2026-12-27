/// Trusted tenant and legal-entity identity supplied by the host.
///
/// These identifiers are deliberately distinct from company identifiers used
/// by some accounting and ledger integrations. Hosts must map them explicitly.
final class AccountingPersistenceScope {
  AccountingPersistenceScope({
    required String tenantId,
    required String legalEntityId,
    required String companyId,
  }) : tenantId = tenantId.trim(),
       legalEntityId = legalEntityId.trim(),
       companyId = companyId.trim() {
    if (this.tenantId.isEmpty ||
        this.legalEntityId.isEmpty ||
        this.companyId.isEmpty) {
      throw ArgumentError(
        'Tenant, legal-entity and company identifiers are required.',
      );
    }
  }

  final String tenantId;
  final String legalEntityId;
  final String companyId;
}

/// Trusted scope for non-ledger Finance snapshots.
///
/// A snapshot scope intentionally omits companyId because snapshot stores
/// are scoped to tenant and legal entity, not the ledger's company mapping.
final class FinanceSnapshotScope {
  FinanceSnapshotScope({
    required String tenantId,
    required String legalEntityId,
  }) : tenantId = tenantId.trim(),
       legalEntityId = legalEntityId.trim() {
    if (this.tenantId.isEmpty || this.legalEntityId.isEmpty) {
      throw ArgumentError('Tenant and legal-entity identifiers are required.');
    }
  }

  final String tenantId;
  final String legalEntityId;
}

/// Keyed store for non-ledger application snapshots only.
///
/// This contract does not promise atomic ledger posting, immutable audit,
/// idempotency, encryption or durable commit semantics.
abstract interface class FinanceSnapshotStore {
  Future<Map<String, dynamic>?> read();
  Future<void> write(Map<String, dynamic> snapshot);
}

/// Host-injected snapshot boundary. Implementations bind every store to the
/// authenticated scope and must never trust scope values from snapshot data.
abstract interface class FinanceSnapshotStorage {
  FinanceSnapshotScope get scope;
  FinanceSnapshotStore forKey(String storageKey);
}
