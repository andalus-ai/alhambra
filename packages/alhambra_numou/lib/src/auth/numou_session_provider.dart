import 'package:alhambra_identity/alhambra_identity.dart';

import '../tenancy/numou_tenant_context_manager.dart';
import 'numou_token_store.dart';

/// Secure/local session snapshot port used to restore Alhambra identity state.
abstract interface class NumouSessionStore {
  Future<Session?> read();

  Future<void> clear();
}

/// Optional server-side revocation port supplied by the host's OIDC integration.
abstract interface class NumouSessionRevoker {
  Future<void> revoke(Session session);
}

/// Adapts a restored Numou session to Alhambra's existing IdentityProvider.
///
/// Session creation is owned by the configured OIDC sign-in flow; this class
/// does not invent a password-login endpoint or trust client-side role claims.
final class NumouSessionProvider implements IdentityProvider {
  const NumouSessionProvider({
    required NumouSessionStore sessionStore,
    required NumouSessionRevoker sessionRevoker,
    required NumouTokenStore tokenStore,
    NumouTenantContextManager? tenantContextManager,
  })  : _sessionStore = sessionStore,
        _sessionRevoker = sessionRevoker,
        _tokenStore = tokenStore,
        _tenantContextManager = tenantContextManager;

  final NumouSessionStore _sessionStore;
  final NumouSessionRevoker _sessionRevoker;
  final NumouTokenStore _tokenStore;
  final NumouTenantContextManager? _tenantContextManager;

  @override
  Future<Session?> currentSession() async {
    final session = await _sessionStore.read();
    if (session == null || session.isExpired) return null;
    return session;
  }

  @override
  Future<Principal?> currentPrincipal() async =>
      (await currentSession())?.principal;

  @override
  Future<void> signOut() async {
    Object? failure;
    StackTrace? failureStack;

    void captureFailure(Object error, StackTrace stackTrace) {
      if (failure == null) {
        failure = error;
        failureStack = stackTrace;
      }
    }

    Session? session;
    try {
      session = await _sessionStore.read();
    } catch (error, stackTrace) {
      // A corrupt/unavailable session record must not prevent local credential
      // cleanup. Preserve the read error after attempting both clear actions.
      captureFailure(error, stackTrace);
    }

    if (session != null) {
      try {
        await _sessionRevoker.revoke(session);
      } catch (error, stackTrace) {
        captureFailure(error, stackTrace);
      }
    }

    // Clear the shared tenant context first so its configured lifecycle hook
    // can invalidate the previous tenant's cache namespace. Still attempt the
    // token-store clear independently if that operation fails.
    if (_tenantContextManager != null) {
      try {
        await _tenantContextManager.clear();
      } catch (error, stackTrace) {
        captureFailure(error, stackTrace);
      }
    }

    // Always attempt both local clears, even if reading the session, remote
    // revocation, or the first clear failed. Preserve the first failure.
    try {
      await _sessionStore.clear();
    } catch (error, stackTrace) {
      captureFailure(error, stackTrace);
    }
    try {
      await _tokenStore.clear();
    } catch (error, stackTrace) {
      captureFailure(error, stackTrace);
    }

    if (failure != null) {
      Error.throwWithStackTrace(failure!, failureStack!);
    }
  }
}
