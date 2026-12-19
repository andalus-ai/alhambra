import 'package:alhambra_network/alhambra_network.dart';

import 'numou_token_set.dart';
import 'numou_token_store.dart';

/// Bridges secure Numou token storage into Alhambra's network auth contract.
///
/// The host injects the secure store and provider-specific refresh exchange.
/// Concurrent 401/expiry refresh attempts share one in-flight operation.
final class NumouAuthTokenProvider implements AuthTokenProvider {
  NumouAuthTokenProvider({
    required NumouTokenStore tokenStore,
    required NumouTokenRefresher tokenRefresher,
    this.refreshLeeway = const Duration(seconds: 30),
  })  : _tokenStore = tokenStore,
        _tokenRefresher = tokenRefresher {
    if (refreshLeeway.isNegative) {
      throw ArgumentError.value(refreshLeeway, 'refreshLeeway');
    }
  }

  final NumouTokenStore _tokenStore;
  final NumouTokenRefresher _tokenRefresher;
  final Duration refreshLeeway;

  Future<AuthToken?>? _refreshInFlight;

  @override
  Future<AuthToken?> getToken() async {
    final tokens = await _tokenStore.read();
    if (tokens == null || tokens.accessToken.trim().isEmpty) return null;

    final refreshAt = tokens.expiresAt.subtract(refreshLeeway);
    if (DateTime.now().isBefore(refreshAt)) {
      return _toAuthToken(tokens);
    }
    return refreshToken();
  }

  @override
  Future<AuthToken?> refreshToken() {
    final pending = _refreshInFlight;
    if (pending != null) return pending;

    final refresh = _refreshFromStore();
    _refreshInFlight = refresh;
    return refresh.whenComplete(() {
      if (identical(_refreshInFlight, refresh)) {
        _refreshInFlight = null;
      }
    });
  }

  Future<AuthToken?> _refreshFromStore() async {
    final current = await _tokenStore.read();
    final refreshToken = current?.refreshToken;
    if (refreshToken == null || refreshToken.trim().isEmpty) return null;

    final updated = await _tokenRefresher.refresh(refreshToken);
    if (updated.accessToken.trim().isEmpty) {
      throw StateError('The identity provider returned an empty access token.');
    }
    if (_tokenStore case final NumouVersionedTokenStore versionedStore) {
      final replaced = await versionedStore.writeIfCurrent(
        expectedAccessToken: current!.accessToken,
        tokens: updated,
      );
      if (!replaced) return null;
    } else {
      await _tokenStore.write(updated);
    }
    return _toAuthToken(updated);
  }

  AuthToken _toAuthToken(NumouTokenSet tokens) => AuthToken(
        value: tokens.accessToken,
        tokenType: tokens.tokenType,
        expiresAt: tokens.expiresAt,
      );
}
