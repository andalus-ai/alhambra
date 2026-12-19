import '../auth/numou_token_set.dart';
import 'numou_tenant_context.dart';
import 'numou_tenant_context_store.dart';

/// Coordinates tenant switching without introducing a second auth/session
/// authority. The host begins a switch before requesting tenant exchange and
/// activates only the latest successful exchange result.
final class NumouTenantContextManager {
  NumouTenantContextManager({required NumouTenantContextStore store})
      : _store = store;

  final NumouTenantContextStore _store;
  Future<void> _writeTail = Future<void>.value();
  int _switchRevision = 0;

  /// Starts a tenant switch, invalidates the previous local context and
  /// credentials, and returns a revision ticket for the exchange operation.
  ///
  /// If another switch starts before an earlier exchange completes, the
  /// earlier ticket becomes stale and its response cannot activate.
  Future<int> beginSwitch() {
    final revision = ++_switchRevision;
    final operation =
        _writeTail.catchError((Object _) {}).then((_) => _store.clear());
    _writeTail = operation;
    return operation.then((_) => revision);
  }

  /// Current metadata is returned only while its corresponding access
  /// credential is present and unexpired. This is a local convenience
  /// snapshot, not an authorization decision.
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

  /// Activates a tenant using credentials returned by Numou's successful
  /// tenant-exchange response. Returns false when [switchRevision] is stale.
  ///
  /// The store must persist context and credentials atomically. The versioned
  /// token-store contract also prevents an older in-flight refresh from
  /// overwriting credentials after this switch.
  Future<bool> activate({
    required int switchRevision,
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
        .then((_) async {
          if (switchRevision != _switchRevision) return false;
          await _store.activate(context: context, tokens: tenantBoundTokens);
          return true;
        });
    _writeTail = operation.then<void>((_) {});
    return operation;
  }

  /// Clears tenant context and credentials and invalidates all outstanding
  /// exchange tickets. Use for sign-out, revocation or return to tenant choice.
  Future<void> clear() {
    ++_switchRevision;
    final operation =
        _writeTail.catchError((Object _) {}).then((_) => _store.clear());
    _writeTail = operation;
    return operation;
  }
}
