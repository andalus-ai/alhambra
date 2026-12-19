import '../auth/numou_token_set.dart';
import '../auth/numou_token_store.dart';
import 'numou_tenant_context.dart';

/// Atomic persistence boundary for the active tenant context and its
/// tenant-bound credentials.
///
/// Production implementations must commit [activate] as one durable update:
/// a crash must not leave the new tenant metadata paired with old credentials,
/// or new credentials paired with stale tenant metadata. [clear] must remove
/// both the tenant context and credentials. Token reads/writes remain
/// compatible with [NumouAuthTokenProvider].
abstract interface class NumouTenantContextStore implements NumouVersionedTokenStore {
  Future<NumouTenantContext?> readContext();

  /// Atomically replaces the active context and the access/refresh tokens
  /// returned by Numou's successful tenant-exchange response.
  Future<void> activate({
    required NumouTenantContext context,
    required NumouTokenSet tokens,
  });
}
