import 'numou_tenant_context_manager.dart';

/// Identifies the tenant generation under which an operation was started.
///
/// This is local lifecycle metadata, not an authorization credential.
final class NumouTenantRequestLease {
  const NumouTenantRequestLease._({
    required this.tenantId,
    required this.revision,
  });

  final String tenantId;
  final int revision;
}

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
}
