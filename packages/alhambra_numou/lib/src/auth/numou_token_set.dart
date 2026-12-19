/// OAuth/OIDC token material returned by the host's trusted auth flow.
///
/// Keep instances in a secure-store implementation. Never log or serialize
/// this object to diagnostics.
final class NumouTokenSet {
  const NumouTokenSet({
    required this.accessToken,
    required this.expiresAt,
    this.refreshToken,
    this.tokenType = 'Bearer',
  });

  final String accessToken;
  final String? refreshToken;
  final String tokenType;
  final DateTime expiresAt;

  bool get isExpired => !DateTime.now().isBefore(expiresAt);

  @override
  String toString() => 'NumouTokenSet(expired: $isExpired, refreshable: ${refreshToken != null})';
}
