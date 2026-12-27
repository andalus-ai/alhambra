import 'package:alhambra_data/alhambra_data.dart';

/// Invalidates local cache data owned by a Numou tenant.
///
/// Wire [invalidateTenant] to [NumouTenantContextManager.onTenantInvalidated].
/// The tenant identifier is used only as a local namespace; this class does not
/// establish authorization, encrypt cache data, or clear global cache entries.
final class NumouTenantCacheLifecycle {
  const NumouTenantCacheLifecycle({required PartitionedCache cache})
      : _cache = cache;

  final PartitionedCache _cache;

  /// Clears exactly the namespace for [tenantId].
  Future<void> invalidateTenant(String tenantId) {
    if (tenantId.trim().isEmpty) {
      throw ArgumentError.value(tenantId, 'tenantId', 'Must not be empty.');
    }
    return _cache.clearNamespace(tenantId);
  }
}
