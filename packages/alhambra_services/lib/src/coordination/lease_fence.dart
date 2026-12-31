/// Immutable proof of one lease ownership generation.
///
/// A fencing token is monotonically increasing per [scopeKey]. Every durable
/// writer protected by this lease must reject a token lower than the greatest
/// token already accepted for that scope. [leaseId] is an opaque owner token;
/// it is not an authorization credential.
final class LeaseFence {
  const LeaseFence({
    required this.scopeKey,
    required this.ownerId,
    required this.leaseId,
    required this.fencingToken,
  });

  final String scopeKey;
  final String ownerId;
  final String leaseId;
  final int fencingToken;

  @override
  bool operator ==(Object other) =>
      other is LeaseFence &&
      scopeKey == other.scopeKey &&
      ownerId == other.ownerId &&
      leaseId == other.leaseId &&
      fencingToken == other.fencingToken;

  @override
  int get hashCode => Object.hash(scopeKey, ownerId, leaseId, fencingToken);

  bool get isValid =>
      scopeKey.trim().isNotEmpty &&
      ownerId.trim().isNotEmpty &&
      leaseId.trim().isNotEmpty &&
      fencingToken > 0;
}

/// A successful backend lease acquisition or renewal.
final class LeaseGrant {
  const LeaseGrant({required this.fence, required this.expiresAt});

  final LeaseFence fence;
  final DateTime expiresAt;
}

/// Backend-owned atomic lease persistence.
///
/// Implementations MUST use an authoritative backend clock and linearizable
/// per-scope operations. Acquisition of an absent/expired lease must atomically
/// increment a durable, never-reused fencing token. Renewal must compare the
/// complete fence and must not resurrect an expired lease. Release must compare
/// the complete fence so an old owner cannot release a successor's lease.
///
/// Every protected write path must independently reject stale fencing tokens;
/// a lease coordinator cannot stop a paused process from resuming after expiry.
/// In-memory implementations are test-only and do not satisfy multi-process
/// durability.
abstract interface class LeaseStorePort {
  Future<LeaseGrant?> tryAcquire({
    required String scopeKey,
    required String ownerId,
    required Duration leaseDuration,
  });

  /// Returns the renewed grant, or null when ownership has expired or changed.
  Future<LeaseGrant?> renew({
    required LeaseFence fence,
    required Duration leaseDuration,
  });

  /// Returns false when this exact owner generation no longer owns the lease.
  Future<bool> release({required LeaseFence fence});
}
