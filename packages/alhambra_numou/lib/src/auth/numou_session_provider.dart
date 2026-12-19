import 'package:alhambra_identity/alhambra_identity.dart';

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
  })  : _sessionStore = sessionStore,
        _sessionRevoker = sessionRevoker,
        _tokenStore = tokenStore;

  final NumouSessionStore _sessionStore;
  final NumouSessionRevoker _sessionRevoker;
  final NumouTokenStore _tokenStore;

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
    final session = await _sessionStore.read();
    try {
      if (session != null) {
        await _sessionRevoker.revoke(session);
      }
    } finally {
      // Always remove the local session even if remote revocation is offline.
      try {
        await _sessionStore.clear();
      } finally {
        await _tokenStore.clear();
      }
    }
  }
}
