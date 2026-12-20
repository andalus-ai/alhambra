import 'package:alhambra_network/alhambra_network.dart';

import '../numou_client.dart';

/// Client for Numou's versioned tenant-selection endpoints.
///
/// Construct the underlying [NumouClient] with `apiPrefix: '/api/v2'`.
/// Wire DTOs are deliberately supplied by the caller until Numou publishes a
/// separately versioned request/response schema artifact.
final class NumouTenantSelectionClient {
  const NumouTenantSelectionClient({required NumouClient client})
      : _client = client;

  static const String tenantDiscoveryPath = 'auth/tenants';
  static const String tenantExchangePath = 'auth/tenant-exchange';

  final NumouClient _client;

  /// Discovers the active tenant memberships available to the authenticated
  /// identity. The selection credential is intended only for this endpoint
  /// and the exchange endpoint; Numou enforces that restriction server-side.
  Future<NetworkResponse<T>> discoverTenants<T>({
    required T Function(Object? body) decoder,
    Map<String, String> headers = const {},
    String? requestId,
  }) =>
      _client.get<T>(
        tenantDiscoveryPath,
        headers: headers,
        requestId: requestId,
        decoder: decoder,
      );

  /// Exchanges a caller-selected tenant with Numou.
  ///
  /// [request] must be encoded according to the deployed Numou v2 contract.
  /// Numou rechecks active membership before issuing tenant-bound credentials;
  /// this client never treats the selected identifier as trusted authority.
  Future<NetworkResponse<T>> exchangeTenant<T>({
    required Object? request,
    required T Function(Object? body) decoder,
    Map<String, String> headers = const {},
    String? idempotencyKey,
    String? requestId,
  }) =>
      _client.post<T>(
        tenantExchangePath,
        body: request,
        headers: headers,
        idempotencyKey: idempotencyKey,
        requestId: requestId,
        decoder: decoder,
      );
}
