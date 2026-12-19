import 'package:alhambra_network/alhambra_network.dart';
import 'package:alhambra_numou/alhambra_numou.dart';
import 'package:test/test.dart';

void main() {
  group('NumouApiError', () {
    test('normalizes common HTTP statuses without retaining response body', () {
      final cases = <int, NumouApiErrorKind>{
        401: NumouApiErrorKind.unauthenticated,
        403: NumouApiErrorKind.forbidden,
        404: NumouApiErrorKind.notFound,
        409: NumouApiErrorKind.conflict,
        429: NumouApiErrorKind.rateLimited,
        503: NumouApiErrorKind.server,
        422: NumouApiErrorKind.client,
      };
      for (final entry in cases.entries) {
        final error = NumouApiError.fromResponse(NetworkResponse<Object?>(
          statusCode: entry.key,
          data: const {'sensitive': 'must-not-be-copied'},
          headers: const {'X-Request-ID': 'req-1', 'Retry-After': '3'},
        ));
        expect(error.kind, entry.value);
        expect(error.requestId, 'req-1');
        expect(error.retryAfter, '3');
      }
    });

    test('fail-fast helper throws normalized exception only for non-2xx', () {
      expect(
        () => requireNumouSuccess(NetworkResponse<Object?>(statusCode: 409)),
        throwsA(isA<NumouApiException>()),
      );
      expect(
        () => requireNumouSuccess(NetworkResponse<Object?>(statusCode: 204)),
        returnsNormally,
      );
    });
  });

  group('NumouExponentialBackoffRetryPolicy', () {
    const policy = NumouExponentialBackoffRetryPolicy(maxRetries: 2);

    NetworkRequest request(RequestMethod method, {String? key}) =>
        NetworkRequest(
          method: method,
          path: '/api/v1/resource',
          idempotencyKey: key,
        );

    test('retries safe methods for transient statuses', () {
      expect(policy.shouldRetry(
        request: request(RequestMethod.get),
        retryCount: 0,
        statusCode: 503,
      ), isTrue);
      expect(policy.shouldRetry(
        request: request(RequestMethod.get),
        retryCount: 0,
        statusCode: 403,
      ), isFalse);
    });

    test('requires idempotency key for POST and PATCH', () {
      expect(policy.shouldRetry(
        request: request(RequestMethod.post),
        retryCount: 0,
        statusCode: 503,
      ), isFalse);
      expect(policy.shouldRetry(
        request: request(RequestMethod.post, key: 'op-1'),
        retryCount: 0,
        statusCode: 503,
      ), isTrue);
      expect(policy.shouldRetry(
        request: request(RequestMethod.patch, key: 'op-1'),
        retryCount: 0,
        statusCode: 503,
      ), isTrue);
    });

    test('bounds retries and exponential delay', () {
      expect(policy.shouldRetry(
        request: request(RequestMethod.get),
        retryCount: 2,
        statusCode: 503,
      ), isFalse);
      expect(policy.delay(retryCount: 1), const Duration(milliseconds: 600));
    });
  });

  group('NumouClient reliability', () {
    test('adds request correlation and reports metadata-only events', () async {
      final network = _QueueNetworkClient([
        const NetworkResponse<Object?>(statusCode: 200),
      ]);
      final events = <NumouRequestEvent>[];
      final client = NumouClient(network: network, observer: events.add);

      await client.get<void>('orders', requestId: 'req-42');

      expect(network.requests.single.headers['X-Request-ID'], 'req-42');
      expect(events.single.requestId, 'req-42');
      expect(events.single.path, '/api/v1/orders');
      expect(events.single.statusCode, 200);
    });

    test('retries transient response only when request is replay-safe', () async {
      final network = _QueueNetworkClient([
        const NetworkResponse<Object?>(statusCode: 503),
        const NetworkResponse<Object?>(statusCode: 200),
      ]);
      final client = NumouClient(
        network: network,
        retryPolicy: const _ImmediateRetryPolicy(),
      );

      final response = await client.get<void>('orders');

      expect(response.statusCode, 200);
      expect(network.requests, hasLength(2));
    });

    test('does not retry POST without idempotency key', () async {
      final network = _QueueNetworkClient([
        const NetworkResponse<Object?>(statusCode: 503),
        const NetworkResponse<Object?>(statusCode: 200),
      ]);
      final client = NumouClient(
        network: network,
        retryPolicy: const _ImmediateRetryPolicy(),
      );

      final response = await client.post<void>('orders', body: const {});

      expect(response.statusCode, 503);
      expect(network.requests, hasLength(1));
    });

    test('retries POST only when an idempotency key is present', () async {
      final network = _QueueNetworkClient([
        const NetworkResponse<Object?>(statusCode: 503),
        const NetworkResponse<Object?>(statusCode: 201),
      ]);
      final client = NumouClient(
        network: network,
        retryPolicy: const _ImmediateRetryPolicy(),
      );

      final response = await client.post<void>(
        'orders',
        body: const {},
        idempotencyKey: 'create-order-1',
      );

      expect(response.statusCode, 201);
      expect(network.requests, hasLength(2));
      expect(network.requests.first.idempotencyKey, 'create-order-1');
    });

    test('preserves caller correlation header without duplicating it', () async {
      final network = _QueueNetworkClient([
        const NetworkResponse<Object?>(statusCode: 200),
      ]);
      final client = NumouClient(network: network);

      await client.get<void>(
        'orders',
        requestId: 'generated',
        headers: const {'x-request-id': 'caller-value'},
      );

      expect(network.requests.single.headers, {'x-request-id': 'caller-value'});
    });

    test('observer failure cannot break the request', () async {
      final network = _QueueNetworkClient([
        const NetworkResponse<Object?>(statusCode: 200),
      ]);
      final client = NumouClient(
        network: network,
        observer: (_) => throw StateError('telemetry failure'),
      );

      expect((await client.get<void>('orders')).statusCode, 200);
    });
  });
}

final class _ImmediateRetryPolicy implements NumouRetryPolicy {
  const _ImmediateRetryPolicy();

  @override
  Duration delay({required int retryCount}) => Duration.zero;

  @override
  bool shouldRetry({
    required NetworkRequest request,
    required int retryCount,
    int? statusCode,
    Object? error,
  }) =>
      retryCount < 1 &&
      statusCode == 503 &&
      (request.method == RequestMethod.get ||
          (request.idempotencyKey?.isNotEmpty ?? false));
}

final class _QueueNetworkClient implements NetworkClient {
  _QueueNetworkClient(this.responses);
  final List<NetworkResponse<Object?>> responses;
  final List<NetworkRequest> requests = [];

  @override
  Future<NetworkResponse<T>> send<T>(
    NetworkRequest request, {
    T Function(Object? body)? decoder,
  }) async {
    requests.add(request);
    final response = responses.removeAt(0);
    return NetworkResponse<T>(
      statusCode: response.statusCode,
      data: decoder == null ? null : decoder(response.data),
      headers: response.headers,
    );
  }

  @override
  Future<NetworkResponse<T>> get<T>(String path, {
    Map<String, String>? headers,
    Map<String, Object?>? query,
    T Function(Object? body)? decoder,
  }) => throw UnimplementedError();
  @override
  Future<NetworkResponse<T>> post<T>(String path, {
    Object? body,
    Map<String, String>? headers,
    T Function(Object? body)? decoder,
  }) => throw UnimplementedError();
  @override
  Future<NetworkResponse<T>> put<T>(String path, {
    Object? body,
    Map<String, String>? headers,
    T Function(Object? body)? decoder,
  }) => throw UnimplementedError();
  @override
  Future<NetworkResponse<T>> patch<T>(String path, {
    Object? body,
    Map<String, String>? headers,
    T Function(Object? body)? decoder,
  }) => throw UnimplementedError();
  @override
  Future<NetworkResponse<T>> delete<T>(String path, {
    Map<String, String>? headers,
    T Function(Object? body)? decoder,
  }) => throw UnimplementedError();
}
