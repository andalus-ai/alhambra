import 'package:alhambra_network/alhambra_network.dart';
import 'package:alhambra_numou/alhambra_numou.dart';
import 'package:test/test.dart';

void main() {
  group('NumouClient', () {
    test('applies the versioned API prefix and preserves request metadata',
        () async {
      final network = _RecordingNetworkClient();
      final client = NumouClient(network: network);

      await client.post<void>(
        'orders',
        body: const {'sku': 'SKU-1'},
        query: const {'include': 'lines'},
        headers: const {'X-Request-Id': 'req-1'},
        idempotencyKey: 'op-1',
      );

      final request = network.lastRequest!;
      expect(request.method, RequestMethod.post);
      expect(request.path, '/api/v1/orders');
      expect(request.query, {'include': 'lines'});
      expect(request.headers, {'X-Request-Id': 'req-1'});
      expect(request.body, {'sku': 'SKU-1'});
      expect(request.idempotencyKey, 'op-1');
    });

    test('supports a documented custom API prefix', () async {
      final network = _RecordingNetworkClient();
      final client = NumouClient(network: network, apiPrefix: '/gateway/v1');

      await client.get<void>('identity/me');

      expect(network.lastRequest!.path, '/gateway/v1/identity/me');
    });

    test('rejects absolute, traversal and query-bearing resource paths', () {
      final client = NumouClient(network: _RecordingNetworkClient());

      expect(() => client.get<void>('/https://example.test'), throwsArgumentError);
      expect(() => client.get<void>('../admin'), throwsArgumentError);
      expect(() => client.get<void>('orders?tenant=other'), throwsArgumentError);
    });

    test('rejects invalid API prefixes', () {
      expect(
        () => NumouClient(
          network: _RecordingNetworkClient(),
          apiPrefix: '/api/../admin',
        ),
        throwsArgumentError,
      );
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
