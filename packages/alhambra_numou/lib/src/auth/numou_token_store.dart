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
