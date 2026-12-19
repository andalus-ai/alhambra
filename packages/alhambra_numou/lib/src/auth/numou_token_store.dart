import 'numou_token_set.dart';

/// Secure persistence port. Implement with platform secure storage
/// (Keychain/Keystore or an approved equivalent), never plain preferences.
abstract interface class NumouTokenStore {
  Future<NumouTokenSet?> read();

  Future<void> write(NumouTokenSet tokens);

  Future<void> clear();
}

/// Performs the deployment-specific OAuth/OIDC refresh exchange.
///
/// This deliberately leaves token endpoint URLs, client authentication,
/// PKCE and provider-specific payloads to the configured identity provider.
abstract interface class NumouTokenRefresher {
  Future<NumouTokenSet> refresh(String refreshToken);
}

/// Optional compare-and-set token persistence contract.
///
/// Implementations use this to prevent a refresh started under an old tenant
/// context from overwriting credentials installed by a later tenant switch.
abstract interface class NumouVersionedTokenStore implements NumouTokenStore {
  /// Replaces tokens only when the currently stored access token still equals
  /// [expectedAccessToken]. Returns false when the token context has changed.
  Future<bool> writeIfCurrent({
    required String expectedAccessToken,
    required NumouTokenSet tokens,
  });
}
