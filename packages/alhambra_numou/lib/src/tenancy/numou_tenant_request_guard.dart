import 'numou_tenant_context_manager.dart';

/// Raised when a tenant-scoped operation completes after its tenant context
/// has been switched, cleared, or otherwise invalidated.
final class NumouStaleTenantRequestException implements Exception {
  const NumouStaleTenantRequestException({
    required this.tenantId,
  });

  final String tenantId;

  @override
  String toString() =>
      'Tenant-scoped result for "$tenantId" is no longer current.';
}

/// Raised when an operation requires an active tenant but none is available.
final class NumouTenantContextUnavailableException implements Exception {
  const NumouTenantContextUnavailableException();

  @override
  String toString() => 'An active tenant-bound session is required.';
}

/// Guards consumption of tenant-scoped operation results.
///
/// The supplied operation should include the network request and any response
/// decoding needed before application state is updated. The guard validates
/// the lease immediately before dispatch and again after completion.
final class NumouTenantRequestGuard {
  const NumouTenantRequestGuard({
    required NumouTenantContextManager contextManager,
  }) : _contextManager = contextManager;

  final NumouTenantContextManager _contextManager;

  /// Runs [operation] only while [lease] is current and rejects a result if
  /// tenant switching or sign-out invalidates the lease while it is in flight.
  ///
  /// This does not cancel transport work or reverse server-side effects.
  Future<T> run<T>({
    required NumouTenantRequestLease lease,
    required Future<T> Function() operation,
  }) async {
    if (!await _contextManager.isRequestLeaseCurrent(lease)) {
      throw NumouStaleTenantRequestException(tenantId: lease.tenantId);
    }

    final result = await operation();

    if (!await _contextManager.isRequestLeaseCurrent(lease)) {
      throw NumouStaleTenantRequestException(tenantId: lease.tenantId);
    }

    return result;
  }

  /// Captures the current tenant lease and runs one tenant-scoped operation.
  ///
  /// Passes the opaque [NumouTenantRequestLease] to [operation] so callers can
  /// partition local repository/cache work by [NumouTenantRequestLease.tenantId]
  /// without treating that identifier as authorization. The operation should
  /// include the complete remote request and decoding step. A fresh lease is
  /// captured for every independently initiated operation.
  ///
  /// Throws [NumouTenantContextUnavailableException] when no active,
  /// unexpired tenant-bound credential is available, and
  /// [NumouStaleTenantRequestException] when the context changes before or
  /// during the operation.
  ///
  /// This convenience method does not cancel transport work or reverse
  /// server-side effects. Numou remains the server-side authorization
  /// authority.
  Future<T> runCurrent<T>({
    required Future<T> Function(NumouTenantRequestLease lease) operation,
  }) async {
    final lease = await _contextManager.captureRequestLease();
    if (lease == null) {
      throw const NumouTenantContextUnavailableException();
    }
    return run<T>(
      lease: lease,
      operation: () => operation(lease),
    );
  }
}
