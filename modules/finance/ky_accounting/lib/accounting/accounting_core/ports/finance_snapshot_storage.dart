/// Keyed snapshot interface for non-ledger Finance application state.
///
/// Each returned store is scoped by the host to the authenticated tenant and
/// legal entity. Implementations must not infer scope from snapshot contents,
/// UI selection, locale or an untrusted request. This interface is not an
/// authoritative ledger transaction API and does not promise atomic posting.
abstract interface class FinanceSnapshotStore {
  Future<Map<String, dynamic>?> read();
  Future<void> write(Map<String, dynamic> snapshot);
}

/// Host boundary for Finance snapshots. The implementation must bind every
/// store returned by [forKey] to a trusted tenant and legal-entity context.
abstract interface class FinanceSnapshotStorage {
  FinanceSnapshotStore forKey(String storageKey);
}
