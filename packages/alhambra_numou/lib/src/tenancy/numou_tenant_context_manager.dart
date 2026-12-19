import '../auth/numou_token_set.dart';
import 'numou_tenant_context.dart';
import 'numou_tenant_context_store.dart';

/// Coordinates tenant switching without introducing a second auth/session
/// authority. The host calls [activate] only after a successful Numou
/// tenant-exchange response has been decoded and validated.
final class NumouTenantContextManager {
  NumouTenantContextManager({required NumouTenantContextStore store})
      : _store = store;

  final NumouTenantContextStore _store;
  Future<void> _writeTail = Future<void>.value();

  /// Current metadata is returned only while its corresponding access
  /// credential is present and unexpired.
  ///
  /// This is a local convenience snapshot, not an authorization decision.
  Future<NumouTenantContext?> currentContext() async {
    await _writeTail.catchError((Object _) {});
    final context = await _store.readContext();
    if (context == null) return null;

    final tokens = await _store.read();
    if (tokens == null ||
        tokens.accessToken.trim().isEmpty ||
        !DateTime.now().isBefore(tokens.expiresAt)) {
      return null;
    }
    return context;
  }

  /// Activates a tenant using the credential returned by Numou's exchange
  /// endpoint. The store must persist context and credentials atomically.
  ///
  /// Calls are serialized in invocation order so overlapping tenant switches
  /// cannot complete out of order and restore an older tenant unexpectedly.
  Future<void> activate({
    required NumouTenantContext context,
    required NumouTokenSet tenantBoundTokens,
  }) {
    if (tenantBoundTokens.accessToken.trim().isEmpty) {
      throw ArgumentError.value(
        tenantBoundTokens.accessToken,
        'tenantBoundTokens',
        'Access token must not be empty.',
      );
    }
    if (!DateTime.now().isBefore(tenantBoundTokens.expiresAt)) {
      throw ArgumentError.value(
        tenantBoundTokens.expiresAt,
        'tenantBoundTokens',
        'Tenant-bound access token must not be expired.',
      );
    }

    final operation = _writeTail
        .catchError((Object _) {})
        .then((_) => _store.activate(
              context: context,
              tokens: tenantBoundTokens,
            ));
    _writeTail = operation;
    return operation;
  }

  /// Clears the active tenant context and credentials together.
  ///
  /// Use this on sign-out, tenant revocation or when the host deliberately
  /// returns to the account-level tenant-selection state.
  Future<void> clear() {
    final operation =
        _writeTail.catchError((Object _) {}).then((_) => _store.clear());
    _writeTail = operation;
    return operation;
  }
}
