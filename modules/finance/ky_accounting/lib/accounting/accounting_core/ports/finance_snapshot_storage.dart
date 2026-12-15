/// Trusted tenant and legal-entity scope supplied by the host authentication
/// and workspace context. Empty identifiers are rejected.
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

/// Keyed snapshot interface for non-ledger Finance application state.
///
/// This interface is not an authoritative ledger transaction API and does
/// not promise atomic posting, encryption or durable commit semantics.
abstract interface class FinanceSnapshotStore {
  Future<Map<String, dynamic>?> read();
  Future<void> write(Map<String, dynamic> snapshot);
}

/// Host boundary for Finance snapshots. The implementation must expose the
/// trusted authenticated scope and bind every returned store to that scope.
/// Never derive scope from snapshot contents, UI selection, locale or request
/// payloads.
abstract interface class FinanceSnapshotStorage {
  FinanceSnapshotScope get scope;
  FinanceSnapshotStore forKey(String storageKey);
}
