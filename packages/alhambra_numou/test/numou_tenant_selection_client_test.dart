import 'package:alhambra_network/alhambra_network.dart';
import 'package:alhambra_numou/alhambra_numou.dart';
import 'package:test/test.dart';

void main() {
  group('NumouTenantSelectionClient', () {
    test('discovers tenants through the v2 tenant discovery route', () async {
      final network = _RecordingNetworkClient();
      final client = NumouTenantSelectionClient(
        client: NumouClient(network: network, apiPrefix: '/api/v2'),
      );

      await client.discoverTenants<Object?>(
        headers: const {'X-Request-Id': 'req-tenant-list'},
        decoder: (body) => body,
      );

      expect(network.lastRequest!.method, RequestMethod.get);
      expect(network.lastRequest!.path, '/api/v2/auth/tenants');
      expect(network.lastRequest!.headers, {'X-Request-Id': 'req-tenant-list'});
    });

    test('exchanges tenant selection without inventing a wire DTO', () async {
      final network = _RecordingNetworkClient();
      final client = NumouTenantSelectionClient(
        client: NumouClient(network: network, apiPrefix: '/api/v2'),
      );
      const request = 'host-encoded-tenant-selection-request';

      await client.exchangeTenant<Object?>(
        request: request,
        headers: const {'X-Request-Id': 'req-tenant-exchange'},
        idempotencyKey: 'tenant-exchange-1',
        decoder: (body) => body,
      );

      expect(network.lastRequest!.method, RequestMethod.post);
      expect(network.lastRequest!.path, '/api/v2/auth/tenant-exchange');
      expect(network.lastRequest!.body, request);
      expect(network.lastRequest!.headers, {'X-Request-Id': 'req-tenant-exchange'});
      expect(network.lastRequest!.idempotencyKey, 'tenant-exchange-1');
    });

    test('does not silently use the v1 prefix', () async {
      final network = _RecordingNetworkClient();
      final client = NumouTenantSelectionClient(
        client: NumouClient(network: network),
      );

      await client.discoverTenants<void>(decoder: (_) {});

      expect(network.lastRequest!.path, '/api/v1/auth/tenants');
    });
  });
}

final class _RecordingNetworkClient implements NetworkClient {
  NetworkRequest? lastRequest;

  @override
  Future<NetworkResponse<T>> send<T>(
    NetworkRequest request, {
    T Function(Object? body)? decoder,
  }) async {
    lastRequest = request;
    return NetworkResponse<T>(statusCode: 200);
  }

  @override
  Future<NetworkResponse<T>> get<T>(
    String path, {
    Map<String, String>? headers,
    Map<String, Object?>? query,
    T Function(Object? body)? decoder,
  }) => throw UnimplementedError();

  @override
  Future<NetworkResponse<T>> post<T>(
    String path, {
    Object? body,
    Map<String, String>? headers,
    T Function(Object? body)? decoder,
  }) => throw UnimplementedError();

  @override
  Future<NetworkResponse<T>> put<T>(
    String path, {
    Object? body,
    Map<String, String>? headers,
    T Function(Object? body)? decoder,
  }) => throw UnimplementedError();

  @override
  Future<NetworkResponse<T>> patch<T>(
    String path, {
    Object? body,
    Map<String, String>? headers,
    T Function(Object? body)? decoder,
  }) => throw UnimplementedError();

  @override
  Future<NetworkResponse<T>> delete<T>(
    String path, {
    Map<String, String>? headers,
    T Function(Object? body)? decoder,
  }) => throw UnimplementedError();
}
